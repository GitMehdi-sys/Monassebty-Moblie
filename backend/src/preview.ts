import { access } from 'node:fs/promises';
import { createServer } from 'node:http';
import { BlockList } from 'node:net';
import { networkInterfaces } from 'node:os';
import { join, resolve } from 'node:path';
import { pipeline } from 'node:stream/promises';
import send from '@fastify/send';
import type { FastifyInstance } from 'fastify';

// Bind to one private interface. Avoid accidentally sharing on a public IP or VPN.
export function lanAddress(override = process.env.DEMO_LAN_IP) {
  const privateIPs = new BlockList();
  privateIPs.addSubnet('10.0.0.0', 8);
  privateIPs.addSubnet('172.16.0.0', 12);
  privateIPs.addSubnet('192.168.0.0', 16);
  const choices = Object.entries(networkInterfaces()).flatMap(([name, addresses]) =>
    (addresses ?? [])
      .filter(
        (entry) =>
          !entry.internal &&
          entry.family === 'IPv4' &&
          privateIPs.check(entry.address) &&
          (override ? entry.address === override : /^(wl|en|eth|wi-fi|ethernet)/i.test(name)),
      )
      .map((entry) => ({ name, address: entry.address })),
  );
  const chosen = choices.find((x) => /^(wl|wi-fi)/i.test(x.name)) ?? choices[0];
  if (!chosen)
    throw new Error('Connect to Wi-Fi or set DEMO_LAN_IP to a private IPv4 address on this machine.');
  return chosen.address;
}

// Reuse the existing gateway so LAN clients use exactly the same authentication,
// rate limits and single-writer stores as clients on the development computer.
export function preview(gateway: FastifyInstance, root: string) {
  return createServer(async (req, res) => {
    const origin = req.headers.origin;
    if (origin && origin !== 'http://' + req.headers.host) {
      res.writeHead(403).end();
      return;
    }
    const path = req.url?.split('?')[0] ?? '/';
    if (path.startsWith('/api/v1/')) {
      gateway.routing(req, res);
      return;
    }
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      res.writeHead(405).end();
      return;
    }
    try {
      const file = await send(req, path === '/' ? '/index.html' : path, { root, dotfiles: 'ignore' });
      if (file.type !== 'file') {
        file.stream.destroy();
        res.writeHead(404).end();
        return;
      }
      res.writeHead(file.statusCode, { ...file.headers, 'X-Content-Type-Options': 'nosniff' });
      await pipeline(file.stream, res);
    } catch {
      if (!res.headersSent) res.writeHead(500);
      res.end();
    }
  });
}

export async function startPreview(gateway: FastifyInstance, port: number) {
  const root = resolve('../Monassebty-flutter/build/web');
  await access(join(root, 'index.html')).catch(() => {
    throw new Error('Run flutter build web --no-web-resources-cdn in Monassebty-flutter first.');
  });
  const sites: ReturnType<typeof preview>[] = [];
  const close = async () => {
    await Promise.all(sites.map((site) => new Promise<void>((done) => site.close(() => done()))));
  };
  try {
    for (const host of ['127.0.0.1', lanAddress()]) {
      const site = preview(gateway, root);
      await new Promise<void>((done, fail) => {
        site.once('error', fail);
        site.listen(port, host, () => done());
      });
      sites.push(site);
      console.log('Demo preview http://' + host + ':' + port);
    }
  } catch (error) {
    await close();
    throw error;
  }
  return close;
}
