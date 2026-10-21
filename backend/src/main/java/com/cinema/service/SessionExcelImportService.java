package com.cinema.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.cinema.common.BusinessException;
import com.cinema.entity.Cinema;
import com.cinema.entity.Hall;
import com.cinema.entity.Movie;
import com.cinema.entity.Session;
import com.cinema.mapper.CinemaMapper;
import com.cinema.mapper.HallMapper;
import com.cinema.mapper.MovieMapper;
import org.apache.poi.ss.usermodel.Cell;
import org.apache.poi.ss.usermodel.DataFormatter;
import org.apache.poi.ss.usermodel.DateUtil;
import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.ss.usermodel.Workbook;
import org.apache.poi.ss.usermodel.WorkbookFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class SessionExcelImportService {
    private static final List<String> HEADERS = List.of("影片", "放映日期", "放映时间", "影城", "影厅", "价格");
    private static final long MAX_FILE_SIZE = 5L * 1024 * 1024;
    private final MovieMapper movieMapper;
    private final CinemaMapper cinemaMapper;
    private final HallMapper hallMapper;
    private final SessionService sessionService;
    private final DataFormatter formatter = new DataFormatter();

    public SessionExcelImportService(MovieMapper movieMapper, CinemaMapper cinemaMapper,
                                     HallMapper hallMapper, SessionService sessionService) {
        this.movieMapper = movieMapper;
        this.cinemaMapper = cinemaMapper;
        this.hallMapper = hallMapper;
        this.sessionService = sessionService;
    }

    @Transactional(rollbackFor = Exception.class)
    public Map<String, Object> importFile(MultipartFile file, String city) throws IOException {
        if (file == null || file.isEmpty()) throw new BusinessException("请选择 Excel 文件");
        if (file.getSize() > MAX_FILE_SIZE) throw new BusinessException("Excel 文件不能超过 5MB");
        String name = file.getOriginalFilename() == null ? "" : file.getOriginalFilename().toLowerCase();
        if (!name.endsWith(".xlsx") && !name.endsWith(".xls")) {
            throw new BusinessException("一键添加仅支持 .xlsx 或 .xls 文件");
        }
        if (city == null || city.isBlank()) throw new BusinessException("请先选择城市");

        int imported = 0;
        try (Workbook workbook = WorkbookFactory.create(file.getInputStream())) {
            Sheet sheet = workbook.getNumberOfSheets() == 0 ? null : workbook.getSheetAt(0);
            if (sheet == null || sheet.getPhysicalNumberOfRows() == 0) throw new BusinessException("Excel 内容为空");
            validateHeaders(sheet.getRow(0));
            for (int index = 1; index <= sheet.getLastRowNum(); index++) {
                Row row = sheet.getRow(index);
                if (row == null || isBlank(row)) continue;
                int displayRow = index + 1;
                try {
                    String movieTitle = text(row.getCell(0));
                    LocalDate showDate = date(row.getCell(1));
                    LocalTime showTime = time(row.getCell(2));
                    String cinemaName = text(row.getCell(3));
                    String hallName = text(row.getCell(4));
                    BigDecimal price = decimal(row.getCell(5));

                    Movie movie = movieMapper.selectOne(new QueryWrapper<Movie>()
                            .eq("title", movieTitle).last("LIMIT 1"));
                    if (movie == null) throw new BusinessException("未找到影片「" + movieTitle + "」");
                    Cinema cinema = cinemaMapper.selectOne(new QueryWrapper<Cinema>()
                            .eq("city", city.trim()).eq("name", cinemaName).last("LIMIT 1"));
                    if (cinema == null) throw new BusinessException("当前城市未找到影城「" + cinemaName + "」");
                    Hall hall = hallMapper.selectOne(new QueryWrapper<Hall>()
                            .eq("cinema_id", cinema.getId()).eq("name", hallName).last("LIMIT 1"));
                    if (hall == null) throw new BusinessException("影城内未找到影厅「" + hallName + "」");
                    if (price.compareTo(BigDecimal.ZERO) <= 0) throw new BusinessException("价格必须大于 0");

                    Session session = new Session();
                    session.setMovieId(movie.getId());
                    session.setHallId(hall.getId());
                    session.setShowTime(LocalDateTime.of(showDate, showTime));
                    session.setPrice(price);
                    session.setStatus(1);
                    sessionService.create(session);
                    imported++;
                } catch (BusinessException e) {
                    throw new BusinessException("Excel 第 " + displayRow + " 行：" + e.getMessage());
                } catch (RuntimeException e) {
                    throw new BusinessException("Excel 第 " + displayRow + " 行格式不正确：" + e.getMessage());
                }
            }
        }
        if (imported == 0) throw new BusinessException("Excel 中没有可导入的排片数据");
        Map<String, Object> result = new HashMap<>();
        result.put("count", imported);
        result.put("message", "成功导入 " + imported + " 个场次");
        return result;
    }

    private void validateHeaders(Row row) {
        if (row == null) throw new BusinessException("Excel 第一行必须是表头");
        for (int i = 0; i < HEADERS.size(); i++) {
            if (!HEADERS.get(i).equals(text(row.getCell(i)))) {
                throw new BusinessException("Excel 列顺序必须为：" + String.join("、", HEADERS));
            }
        }
    }

    private boolean isBlank(Row row) {
        for (int i = 0; i < HEADERS.size(); i++) if (!text(row.getCell(i)).isBlank()) return false;
        return true;
    }

    private String text(Cell cell) {
        return cell == null ? "" : formatter.formatCellValue(cell).trim();
    }

    private LocalDate date(Cell cell) {
        if (cell != null && cell.getCellType() == org.apache.poi.ss.usermodel.CellType.NUMERIC && DateUtil.isCellDateFormatted(cell)) {
            return cell.getLocalDateTimeCellValue().toLocalDate();
        }
        String value = text(cell);
        for (DateTimeFormatter pattern : Arrays.asList(DateTimeFormatter.ofPattern("yyyy-M-d"), DateTimeFormatter.ofPattern("yyyy/M/d"))) {
            try { return LocalDate.parse(value, pattern); } catch (DateTimeParseException ignored) { }
        }
        throw new BusinessException("放映日期请使用 yyyy-MM-dd");
    }

    private LocalTime time(Cell cell) {
        if (cell != null && cell.getCellType() == org.apache.poi.ss.usermodel.CellType.NUMERIC && DateUtil.isCellDateFormatted(cell)) {
            return cell.getLocalDateTimeCellValue().toLocalTime().withNano(0);
        }
        String value = text(cell);
        for (DateTimeFormatter pattern : Arrays.asList(DateTimeFormatter.ofPattern("H:mm"), DateTimeFormatter.ofPattern("H:mm:ss"))) {
            try { return LocalTime.parse(value, pattern); } catch (DateTimeParseException ignored) { }
        }
        throw new BusinessException("放映时间请使用 HH:mm");
    }

    private BigDecimal decimal(Cell cell) {
        try { return new BigDecimal(text(cell).replace(",", "")); }
        catch (NumberFormatException e) { throw new BusinessException("价格必须是数字"); }
    }
}
