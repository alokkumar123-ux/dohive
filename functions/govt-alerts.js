function phoneDigits(value) {
  return String(value ?? "").replace(/[^0-9]/g, "").slice(-10);
}

async function isAuthorizedAdmin(db, verifiedPhone) {
  // DoHive phone sign-in and the existing ten-digit allowlist use Indian numbers.
  if (typeof verifiedPhone !== "string" || !/^\+91\d{10}$/.test(verifiedPhone)) return false;
  const digits = phoneDigits(verifiedPhone);
  const [admins, config] = await Promise.all([
    db.collection("admins").get(),
    db.collection("config").doc("admins").get(),
  ]);
  const matches = (phone) => phoneDigits(phone) === digits;
  if (admins.docs.some((doc) => {
    const admin = doc.data();
    return admin.isActive !== false &&
      [doc.id, admin.phoneNumber, admin.mobileNumber, admin.phone, admin.mobile].some(matches);
  })) return true;
  const data = config.data() ?? {};
  const phones = data.phones ?? data.numbers ?? data.adminNumbers ?? [];
  return (Array.isArray(phones) ? phones : [phones]).some(matches);
}

function text(value, maxLength = 160) {
  return typeof value === "string" ? value.trim().slice(0, maxLength) : "";
}

function deadlineDate(value) {
  if (typeof value !== "string" || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return null;
  const date = new Date(value + "T00:00:00Z");
  return !Number.isNaN(date.getTime()) && date.toISOString().slice(0, 10) === value ? value : null;
}

function isGovtListingOpen(job, now = Date.now()) {
  if (job?.isGovt !== true || (job.visibility ?? "active") !== "active") return false;
  const legacyDate = /^([0-9]{1,2}) ([A-Za-z]{3}) ([0-9]{4})$/.exec(job.deadline ?? "");
  const months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"];
  const month = legacyDate ? months.indexOf(legacyDate[2].toLowerCase()) + 1 : 0;
  const legacyIso = month > 0
    ? `${legacyDate[3]}-${String(month).padStart(2, "0")}-${legacyDate[1].padStart(2, "0")}`
    : null;
  const end = deadlineDate(job.deadlineDate ?? legacyIso ?? job.deadline);
  const todayInIndia = new Date(now + 330 * 60 * 1000).toISOString().slice(0, 10);
  return end == null || end >= todayInIndia;
}

function createGovtListing(data) {
  const id = text(data?.id, 100);
  const title = text(data?.title);
  const company = text(data?.company);
  const salary = text(data?.salary, 80);
  const inputUrl = text(data?.applyUrl, 2048);
  if (!/^govt_[A-Za-z0-9_-]+$/.test(id) || !title || !company || !salary) return null;

  let url;
  try {
    url = new URL(inputUrl);
  } catch {
    return null;
  }
  if (url.protocol !== "https:" || url.username || url.password) return null;
  const applicationDeadline = deadlineDate(data.deadlineDate);
  if (data.deadlineDate != null && applicationDeadline == null) return null;

  const strings = (input) => Array.isArray(input)
    ? input.slice(0, 10).map((value) => text(value, 300)).filter(Boolean)
    : [];

  return {
    id, title, company, salary,
    companyCategory: "Govt. Department • Official Notification",
    category: "Govt Jobs",
    location: text(data.location) || "All India",
    salaryPeriod: text(data.salaryPeriod, 40) || "per month",
    workType: ["Remote", "Hybrid"].includes(data.workType) ? data.workType : "On-site",
    employmentType: data.employmentType === "Part Time" ? "Part Time" : "Full Time",
    isGovt: true,
    isAdminPosted: true,
    isNationwide: true,
    isVerified: true,
    applyUrl: url.href,
    tags: ["Govt Job", "Admin Verified", "Official Portal"],
    overview: text(data.overview, 6000),
    experience: text(data.experience),
    qualification: text(data.qualification),
    openings: Number.isSafeInteger(data.openings) && data.openings > 0 ? data.openings : 1,
    responsibilities: strings(data.responsibilities),
    perks: strings(data.perks),
    deadline: applicationDeadline
      ? new Intl.DateTimeFormat("en-GB", {day: "numeric", month: "short", year: "numeric", timeZone: "UTC"})
          .format(new Date(applicationDeadline + "T00:00:00Z"))
      : text(data.deadline, 100) || "See official notice",
    deadlineDate: applicationDeadline,
    postedAgo: "Just now",
    postedByUserId: "admin",
  };
}

function canDeliverAlert(preference, publishedAt) {
  const since = preference?.enabledSince;
  return preference?.enabled === true && since != null &&
    (since.seconds < publishedAt.seconds ||
      (since.seconds === publishedAt.seconds && since.nanoseconds <= publishedAt.nanoseconds));
}

module.exports = {canDeliverAlert, createGovtListing, isAuthorizedAdmin, isGovtListingOpen};
