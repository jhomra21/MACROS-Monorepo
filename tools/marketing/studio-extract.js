// Studio renders a video's duration (mm:ss) on the line above its caption, so it sits two lines above the date.
// Studio adds the year to dates from earlier years; posts.csv and the scorer use dates without it.
(() => { const lines = document.body.innerText.split(/\r?\n/).map(line => line.replace(/\u202f/g, " ").trim()).filter(Boolean); const rows = [];

 for (let index = 0; index < lines.length; index += 1) { const created = lines[index].replace(/^([A-Z][a-z]{2} \d{1,2}), \d{4},/, "$1,");

 if (!/^[A-Z][a-z]{2} \d{1,2}, \d{1,2}:\d{2} [AP]M$/.test(created)) continue; const duration = /^\d{1,2}:\d{2}$/.test(lines[index - 2] ?? ""); const caption = (lines[index - 1] ?? "").replace(/[\t\r\n]/g, " ").slice(0, 120); const stats = lines.slice(index + 2, index + 5);

 if (stats.length !== 3) continue; rows.push([created, duration ? "video" : "photo", ...stats, caption].join("\t")); }

 return rows.join("\n"); })()
