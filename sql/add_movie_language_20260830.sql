-- 为影片增加语言分类，供影片列表筛选和卡片标签使用。
ALTER TABLE movie
  ADD COLUMN language VARCHAR(10) NOT NULL DEFAULT '中文' COMMENT '语言：中文/其他' AFTER genre;

-- 现有影片默认按中文处理，明确的海外原声/海外系列影片标记为“其他”。
UPDATE movie SET language = '中文' WHERE language IS NULL OR TRIM(language) = '';
UPDATE movie SET language = '其他' WHERE id IN (
  13, 18, 26, 27, 28, 30, 37, 38, 40, 41, 42, 45, 107, 111, 147
);
