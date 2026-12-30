const assert = require("node:assert/strict");
const test = require("node:test");
const {Timestamp} = require("firebase-admin/firestore");
const {canDeliverAlert, createGovtListing, isAuthorizedAdmin, isGovtListingOpen} = require("./govt-alerts");

test("only a current opt-in at or before publication is eligible", () => {
  const publishTime = new Timestamp(200, 121);
  assert.equal(canDeliverAlert(undefined, publishTime), false);
  assert.equal(canDeliverAlert({enabled: false, enabledSince: publishTime}, publishTime), false);
  assert.equal(canDeliverAlert({enabled: true}, publishTime), false);
  assert.equal(canDeliverAlert({enabled: true, enabledSince: new Timestamp(200, 122)}, publishTime), false);
  assert.equal(canDeliverAlert({enabled: true, enabledSince: new Timestamp(200, 120)}, publishTime), true);
});

test("publishing and alert delivery respect moderation and the India closing date", () => {
  const deadline = {isGovt: true, deadlineDate: "2026-12-11"};
  const lastMinute = Date.parse("2026-12-11T18:29:00Z");
  const nextDay = Date.parse("2026-12-11T18:30:00Z");
  assert.equal(isGovtListingOpen(deadline, lastMinute), true);
  assert.equal(isGovtListingOpen(deadline, nextDay), false);
  assert.equal(isGovtListingOpen({isGovt: true, deadline: "11 Dec 2026"}, nextDay), false);
  assert.equal(isGovtListingOpen({...deadline, visibility: "closed"}, lastMinute), false);
  assert.equal(isGovtListingOpen({...deadline, visibility: "hidden"}, lastMinute), false);
});

test("the backend constructs the verified listing and requires an HTTPS link", () => {
  const draft = {
    id: "govt_1", title: "Clerk", company: "Recruitment Board", salary: "₹25,000",
    isGovt: false, isAdminPosted: false, postedByUserId: "someone",
  };
  assert.equal(createGovtListing({...draft, applyUrl: "http://example.gov.in"}), null);
  assert.equal(createGovtListing({...draft, applyUrl: "https://user@example.gov.in"}), null);
  const job = createGovtListing({...draft, applyUrl: "https://example.gov.in/apply"});
  assert.equal(job.isGovt, true);
  assert.equal(job.isAdminPosted, true);
  assert.equal(job.postedByUserId, "admin");
});

test("only an active admin with a verified Indian phone can publish", async () => {
  const db = {
    collection(name) {
      return name === "admins" ? {
        async get() {
          return {docs: [
            {id: "9000000001", data: () => ({isActive: true})},
            {id: "9000000002", data: () => ({isActive: false})},
          ]};
        },
      } : {doc: () => ({get: async () => ({data: () => ({})})})};
    },
  };
  assert.equal(await isAuthorizedAdmin(db, "+919000000001"), true);
  assert.equal(await isAuthorizedAdmin(db, "+919000000002"), false);
  assert.equal(await isAuthorizedAdmin(db, "+19000000001"), false);
  assert.equal(await isAuthorizedAdmin(db, undefined), false);
});
