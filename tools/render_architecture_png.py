from PIL import Image, ImageDraw, ImageFont
from pathlib import Path


OUT = Path(r"D:\Codex\cinema-system\diagrams\system-architecture.png")
W, H = 1800, 1040

FONT = r"C:\Windows\Fonts\NotoSansSC-VF.ttf"
font_title = ImageFont.truetype(FONT, 46)
font_subtitle = ImageFont.truetype(FONT, 25)
font_head = ImageFont.truetype(FONT, 30)
font_body = ImageFont.truetype(FONT, 23)
font_small = ImageFont.truetype(FONT, 20)

img = Image.new("RGB", (W, H), "#f5f7fb")
d = ImageDraw.Draw(img)

def rounded(box, fill, outline="#d5dbea", radius=24, width=3):
    d.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)

def center_text(x0, y0, x1, text, font, fill="#182235", spacing=8):
    lines = text.split("\n")
    heights = [d.textbbox((0, 0), line, font=font)[3] for line in lines]
    total = sum(heights) + spacing * (len(lines) - 1)
    y = y0 - total / 2
    for line, h in zip(lines, heights):
        box = d.textbbox((0, 0), line, font=font)
        d.text(((x0 + x1 - (box[2] - box[0])) / 2, y), line, font=font, fill=fill)
        y += h + spacing

def arrow(start, end, color="#64748b", width=5, label=None):
    d.line([start, end], fill=color, width=width)
    x1, y1 = start
    x2, y2 = end
    import math
    angle = math.atan2(y2 - y1, x2 - x1)
    size = 17
    p1 = (x2, y2)
    p2 = (x2 - size * math.cos(angle - 0.45), y2 - size * math.sin(angle - 0.45))
    p3 = (x2 - size * math.cos(angle + 0.45), y2 - size * math.sin(angle + 0.45))
    d.polygon([p1, p2, p3], fill=color)
    if label:
        mx, my = (x1 + x2) / 2, (y1 + y2) / 2
        lb = d.textbbox((0, 0), label, font=font_small)
        pad = 8
        d.rounded_rectangle((mx - (lb[2]-lb[0])/2-pad, my-18, mx + (lb[2]-lb[0])/2+pad, my+18), radius=8, fill="#ffffff", outline="#d5dbea")
        d.text((mx-(lb[2]-lb[0])/2, my-(lb[3]-lb[1])/2-2), label, font=font_small, fill="#475569")

# Header
d.text((70, 46), "影院售票系统总体架构", font=font_title, fill="#111827")
d.text((74, 112), "Vue 3 单页应用  +  Spring Boot REST 服务  +  MySQL 数据库", font=font_subtitle, fill="#64748b")
d.line((70, 165, 1730, 165), fill="#d7deea", width=2)

# Main boxes
front = (80, 260, 575, 745)
back = (670, 220, 1130, 785)
data = (1225, 260, 1720, 745)
rounded(front, "#e9f3ff", "#73a9e8")
rounded(back, "#eafaf3", "#69b894")
rounded(data, "#fff5df", "#e0aa4d")

center_text(front[0], 300, front[3], "浏览器端 / 前端 SPA", font_head, "#145da0")
center_text(front[0], 515, front[3], "Vue 3 + Composition API\nVue Router：页面路由\nPinia：登录与全局状态\nElement Plus：表单、表格、分页\nAxios：REST 请求与令牌注入\nECharts：统计图表\nVite：开发服务器 :5173", font_body)

center_text(back[0], 260, back[2], "后端服务 / REST API", font_head, "#18794e")
center_text(back[0], 515, back[2], "Java 21 + Spring Boot 3.3.2\nController：接口入口\nService：业务规则与事务\nMyBatis-Plus：数据访问\nAuth 拦截器：管理员权限\n定时任务：档期与订单状态同步\n运行端口 :8080", font_body)

center_text(data[0], 300, data[2], "数据层 / MySQL 8.0", font_head, "#9a6507")
center_text(data[0], 515, data[2], "DB 数据库（InnoDB / utf8mb4）\n影片、影院、影厅、场次、座位\n用户、订单、评价、优惠券\n钱包流水、任务与收藏\n每日票房汇总表\n视图 + 触发器 + 存储过程", font_body)

# Arrows
arrow((575, 500), (670, 500), label="HTTP / JSON")
arrow((1130, 500), (1225, 500), label="JDBC / SQL")

# File storage card
storage = (675, 865, 1125, 985)
rounded(storage, "#f0ecff", "#a18ad8", radius=18, width=3)
center_text(storage[0], 925, storage[2], "本地文件存储\nuploads/avatars · uploads/posters", font_body, "#5d3e9b")
arrow((900, 785), (900, 865), color="#8b79bd", label="文件上传")

# Footer notes
d.text((80, 1000), "核心链路：用户浏览 → 影片详情 → 选择影院 → 选择场次/座位 → 下单支付 → 订单与统计", font=font_small, fill="#475569")

OUT.parent.mkdir(parents=True, exist_ok=True)
img.save(OUT, "PNG", optimize=True)
print(OUT)
