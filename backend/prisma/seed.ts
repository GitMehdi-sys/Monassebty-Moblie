import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

const venues = [
  {
    id: 'riad', name: 'Riad Les Orangers', area: 'Casablanca', type: 'Garden riad',
    photo: 'garden', gallery: ['dinner', 'garden', 'florals'], capacity: 180,
    rate: '4.9', reviews: 32, price: 18000,
    description: 'A leafy courtyard with indoor dining and a late-night dance floor.',
  },
  {
    id: 'terrace', name: 'Terrasse Atlantique', area: 'Ain Diab', type: 'Oceanfront terrace',
    photo: 'terrace', gallery: ['garden', 'terrace', 'florals'], capacity: 240,
    rate: '4.8', reviews: 21, price: 24000,
    description: 'An open-air terrace with Atlantic views and a covered dining pavilion.',
  },
];

const categories = [
  { id: 'catering', name: 'Catering', description: 'Menus and service' },
  { id: 'photography', name: 'Photography', description: 'Photo and video' },
  { id: 'flowers', name: 'Flowers', description: 'Bouquets and décor' },
];

async function main() {
  for (const venue of venues) {
    await prisma.venue.upsert({ where: { id: venue.id }, create: venue, update: venue });
  }
  for (const category of categories) {
    await prisma.vendorCategory.upsert({ where: { id: category.id }, create: category, update: category });
  }
}

main().finally(() => prisma.$disconnect());
