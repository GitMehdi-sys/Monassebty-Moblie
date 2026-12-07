CREATE TABLE "Venue" (
  "id" TEXT NOT NULL,
  "name" TEXT NOT NULL,
  "area" TEXT NOT NULL,
  "type" TEXT NOT NULL,
  "photo" TEXT NOT NULL,
  "gallery" TEXT[] NOT NULL,
  "capacity" INTEGER NOT NULL,
  "rate" DECIMAL(2,1) NOT NULL,
  "reviews" INTEGER NOT NULL,
  "price" INTEGER NOT NULL,
  "description" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL,
  CONSTRAINT "Venue_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "VendorCategory" (
  "id" TEXT NOT NULL,
  "name" TEXT NOT NULL,
  "description" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "VendorCategory_pkey" PRIMARY KEY ("id")
);
CREATE UNIQUE INDEX "VendorCategory_name_key" ON "VendorCategory"("name");

CREATE TABLE "Planner" (
  "id" UUID NOT NULL,
  "date" DATE NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "updatedAt" TIMESTAMP(3) NOT NULL,
  CONSTRAINT "Planner_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "SavedVenue" (
  "plannerId" UUID NOT NULL,
  "venueId" TEXT NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "SavedVenue_pkey" PRIMARY KEY ("plannerId", "venueId")
);
CREATE INDEX "SavedVenue_venueId_idx" ON "SavedVenue"("venueId");

CREATE TABLE "ChecklistTask" (
  "plannerId" UUID NOT NULL,
  "taskId" TEXT NOT NULL,
  "title" TEXT NOT NULL,
  "complete" BOOLEAN NOT NULL DEFAULT false,
  CONSTRAINT "ChecklistTask_pkey" PRIMARY KEY ("plannerId", "taskId")
);

CREATE TABLE "BudgetItem" (
  "plannerId" UUID NOT NULL,
  "category" TEXT NOT NULL,
  "amount" INTEGER NOT NULL,
  CONSTRAINT "BudgetItem_pkey" PRIMARY KEY ("plannerId", "category")
);

CREATE TABLE "GuestGroup" (
  "plannerId" UUID NOT NULL,
  "name" TEXT NOT NULL,
  "count" INTEGER NOT NULL,
  CONSTRAINT "GuestGroup_pkey" PRIMARY KEY ("plannerId", "name")
);

CREATE TABLE "QuoteRequest" (
  "id" UUID NOT NULL,
  "plannerId" UUID NOT NULL,
  "venueId" TEXT NOT NULL,
  "date" DATE NOT NULL,
  "guests" INTEGER NOT NULL,
  "email" TEXT NOT NULL,
  "message" VARCHAR(2000) NOT NULL,
  "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "QuoteRequest_pkey" PRIMARY KEY ("id")
);
CREATE INDEX "QuoteRequest_plannerId_createdAt_idx" ON "QuoteRequest"("plannerId", "createdAt");
CREATE INDEX "QuoteRequest_venueId_date_idx" ON "QuoteRequest"("venueId", "date");

ALTER TABLE "SavedVenue" ADD CONSTRAINT "SavedVenue_plannerId_fkey" FOREIGN KEY ("plannerId") REFERENCES "Planner"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "SavedVenue" ADD CONSTRAINT "SavedVenue_venueId_fkey" FOREIGN KEY ("venueId") REFERENCES "Venue"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ChecklistTask" ADD CONSTRAINT "ChecklistTask_plannerId_fkey" FOREIGN KEY ("plannerId") REFERENCES "Planner"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "BudgetItem" ADD CONSTRAINT "BudgetItem_plannerId_fkey" FOREIGN KEY ("plannerId") REFERENCES "Planner"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "GuestGroup" ADD CONSTRAINT "GuestGroup_plannerId_fkey" FOREIGN KEY ("plannerId") REFERENCES "Planner"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "QuoteRequest" ADD CONSTRAINT "QuoteRequest_plannerId_fkey" FOREIGN KEY ("plannerId") REFERENCES "Planner"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "QuoteRequest" ADD CONSTRAINT "QuoteRequest_venueId_fkey" FOREIGN KEY ("venueId") REFERENCES "Venue"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
