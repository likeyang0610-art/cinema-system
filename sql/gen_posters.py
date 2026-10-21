# -*- coding: utf-8 -*-
import os, html

movies = [
    (1,"流浪地球3","科幻"),(2,"满江红","喜剧/悬疑"),(3,"长津湖之水门桥","战争/历史"),
    (4,"独行月球","喜剧/科幻"),(5,"唐人街探案3","喜剧/悬疑"),(6,"你好，李焕英","喜剧/家庭"),
    (7,"哪吒之魔童降世","动画/奇幻"),(8,"战狼2","动作/战争"),(9,"红海行动","动作/战争"),
    (10,"消失的她","悬疑/犯罪"),(11,"八角笼中","剧情/体育"),(12,"封神第一部","奇幻/史诗"),
    (13,"流浪地球4·纪元重启","科幻"),(14,"深海救援","动作/灾难"),(15,"宇宙探索编辑部2","喜剧/科幻"),
    (16,"雪域雄鹰","剧情/冒险"),(17,"时光机","爱情/奇幻"),
]
palettes = [
    ("#1a2980","#26d0ce"),("#8e2de2","#4a00e0"),("#f5576c","#f093fb"),
    ("#134e5e","#71b280"),("#c31432","#240b36"),("#373b44","#4286f4"),
    ("#0f2027","#2c5364"),("#7b4397","#dc2430"),("#1d2b64","#f8cdda"),
    ("#2c3e50","#4ca1af"),("#800000","#ff6b6b"),("#000428","#004e92"),
]
outdir = r"D:\Codex\cinema-system\frontend\public\posters"
os.makedirs(outdir, exist_ok=True)

def wrap_title(t, n=3):
    chars = list(t)
    return ["".join(chars[i:i+n]) for i in range(0, len(chars), n)][:3]

for mid, title, genre in movies:
    c1, c2 = palettes[mid % len(palettes)]
    ty = 150
    els = ""
    for ln in wrap_title(title):
        els += f'<text x="150" y="{ty}" text-anchor="middle" font-family="Microsoft YaHei, PingFang SC, sans-serif" font-size="40" font-weight="bold" fill="#fff">{html.escape(ln)}</text>\n'
        ty += 54
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="300" height="450" viewBox="0 0 300 450">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="{c1}"/>
      <stop offset="100%" stop-color="{c2}"/>
    </linearGradient>
    <radialGradient id="r" cx="50%" cy="35%" r="60%">
      <stop offset="0%" stop-color="rgba(255,255,255,.25)"/>
      <stop offset="100%" stop-color="rgba(255,255,255,0)"/>
    </radialGradient>
  </defs>
  <rect width="300" height="450" fill="url(#g)"/>
  <rect width="300" height="450" fill="url(#r)"/>
  <circle cx="30" cy="30" r="70" fill="rgba(255,255,255,.08)"/>
  <circle cx="280" cy="420" r="100" fill="rgba(0,0,0,.12)"/>
  <circle cx="250" cy="80" r="36" fill="rgba(255,255,255,.10)"/>
  <line x1="20" y1="60" x2="280" y2="60" stroke="rgba(255,255,255,.35)" stroke-width="1"/>
  <text x="150" y="40" text-anchor="middle" font-family="Arial, sans-serif" font-size="14" letter-spacing="6" fill="rgba(255,255,255,.8)">CINEMA</text>
  {els}
  <rect x="50" y="380" width="200" height="34" rx="17" fill="rgba(0,0,0,.25)"/>
  <text x="150" y="402" text-anchor="middle" font-family="Microsoft YaHei, sans-serif" font-size="15" fill="#ffe08a">{html.escape(genre)}</text>
  <text x="150" y="438" text-anchor="middle" font-family="Arial, sans-serif" font-size="11" letter-spacing="4" fill="rgba(255,255,255,.55)">2D / IMAX</text>
</svg>'''
    with open(os.path.join(outdir, f"m{mid}.svg"), "w", encoding="utf-8") as f:
        f.write(svg)
print("posters regenerated with Chinese:", os.listdir(outdir).__len__())