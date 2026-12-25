// 주의: game_data.json · events.json 을 옛 원본으로 덮어씁니다. 지금 문장은 JSON 과 tools/i18n/*_src.* 쪽이 최신이므로 다시 돌리지 마세요.
// index.html 의 게시물·규정·사건 데이터를 Godot 프로젝트용 JSON 으로 내보냅니다.
// 사용법 (저장소 루트에서): node godot/tools/export_data.js
const fs = require("fs"), path = require("path"), vm = require("vm");
const html = fs.readFileSync(path.join(__dirname, "../../index.html"), "utf8");
const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m => m[1]);
const sandbox = { window: {} }; vm.createContext(sandbox); vm.runInContext(scripts[0], sandbox);
const D = sandbox.window.MODERATOR_DATA;
const bb = s => s.replace(/<strong>/g, "[b]").replace(/<\/strong>/g, "[/b]");
const days = D.days.map(d => ({
  name: d.name, subtitle: d.subtitle, briefing: bb(d.briefing),
  rules: d.rules.map(r => ({ title: r.title, body: r.body, isNew: !!r.new })),
  posts: d.posts.map(p => ({ id: p.id, author: p.author, name: p.name, ip: p.ip, sector: p.sector,
    title: p.title, content: p.content, category: p.category, tags: p.tags }))
}));
const m = scripts[1].match(/var INTERLUDE_EVENTS = (\[[\s\S]*?\n  \]);/);
const events = vm.runInNewContext(m[1]);
const out = path.join(__dirname, "../data");
fs.writeFileSync(path.join(out, "game_data.json"), JSON.stringify({ slogan: D.slogan, forbiddenWords: D.forbiddenWords, dailyQuota: D.dailyQuota, days }, null, 1));
fs.writeFileSync(path.join(out, "events.json"), JSON.stringify(events, null, 1));
console.log("days", days.length, "events", events.length);
