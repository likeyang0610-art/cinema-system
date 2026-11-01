package com.cinema.service;

import com.cinema.common.BusinessException;
import com.cinema.dto.ConcertRequests.*;
import com.cinema.dto.OrderCreateRequest;
import com.cinema.entity.Order;
import com.cinema.entity.User;
import com.cinema.mapper.OrderMapper;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.*;

@Service
public class ConcertService {
    private final JdbcTemplate db;
    private final OrderMapper orders;
    public ConcertService(JdbcTemplate db, OrderMapper orders) { this.db=db; this.orders=orders; }

    private List<Map<String,Object>> rows(String sql, Object... args) {
        List<Map<String,Object>> rows=db.queryForList(sql,args);
        rows.forEach(row -> row.replaceAll((k,v) -> v instanceof Timestamp t ? t.toLocalDateTime() : v));
        return rows;
    }
    private Map<String,Object> one(String sql, Object... args) {
        List<Map<String,Object>> result=rows(sql,args);
        if(result.isEmpty()) throw new BusinessException(404,"记录不存在");
        return result.get(0);
    }
    private long id(Map<String,Object> row,String key) { return ((Number)row.get(key)).longValue(); }
    private long insert(String sql,Object... args) {
        GeneratedKeyHolder keys=new GeneratedKeyHolder();
        db.update(c -> { var ps=c.prepareStatement(sql,Statement.RETURN_GENERATED_KEYS);
            for(int i=0;i<args.length;i++) ps.setObject(i+1,args[i]); return ps; },keys);
        return Objects.requireNonNull(keys.getKey()).longValue();
    }
    private String text(String value,int max,String label) {
        if(value==null || value.isBlank() || value.trim().length()>max) throw new BusinessException(label+"不能为空且不能超过"+max+"字");
        return value.trim();
    }
    private String optional(String value,int max) {
        if(value!=null && value.length()>max) throw new BusinessException("输入内容过长");
        return value==null?"":value.trim();
    }
    private boolean admin(User u) { return "admin".equals(u.getRole()); }
    private Map<String,Object> agency(long agencyId) {
        return one("SELECT * FROM concert_agency WHERE id=? FOR UPDATE",agencyId);
    }
    private Map<String,Object> manageArtist(long artistId,User u,boolean ownerOnly) {
        Map<String,Object> artist=one("SELECT * FROM concert_artist WHERE id=?",artistId);
        Map<String,Object> a=agency(id(artist,"agency_id"));
        if(!"APPROVED".equals(a.get("status"))) throw new BusinessException(403,"经纪公司尚未通过审核");
        boolean owner=id(a,"owner_id")==u.getId();
        boolean member=!ownerOnly && db.queryForObject("SELECT COUNT(*) FROM concert_artist_member WHERE artist_id=? AND user_id=?",Integer.class,artistId,u.getId())>0;
        if(!admin(u) && !owner && !member) throw new BusinessException(403,"无权管理该艺人");
        return artist;
    }
    private Map<String,Object> manageEvent(long eventId,User u) {
        Map<String,Object> e=one("SELECT * FROM concert_event WHERE id=?",eventId);
        manageArtist(id(e,"artist_id"),u,false);
        return one("SELECT * FROM concert_event WHERE id=? FOR UPDATE",eventId);
    }
    private Map<String,Object> manageSession(long sessionId,User u) {
        Map<String,Object> s=one("SELECT * FROM concert_session WHERE id=?",sessionId);
        manageEvent(id(s,"event_id"),u);
        return one("SELECT * FROM concert_session WHERE id=? FOR UPDATE",sessionId);
    }
    public List<Map<String,Object>> agencies(User u) {
        return admin(u)?rows("SELECT a.*,u.username AS ownerUsername FROM concert_agency a JOIN `user` u ON u.id=a.owner_id ORDER BY a.id DESC")
                :rows("SELECT * FROM concert_agency WHERE owner_id=?",u.getId());
    }
    @Transactional
    public long apply(Agency r,User u) {
        String name=text(r.name(),100,"公司名称"), license=text(r.licenseNo(),64,"统一社会信用代码");
        String contact=text(r.contactName(),50,"联系人"), phone=text(r.contactPhone(),30,"联系电话");
        // Lock the user to serialize first applications from the same account.
        db.queryForList("SELECT id FROM `user` WHERE id=? FOR UPDATE",u.getId());
        List<Map<String,Object>> old=rows("SELECT * FROM concert_agency WHERE owner_id=? FOR UPDATE",u.getId());
        if(!old.isEmpty()) {
            if(!"REJECTED".equals(old.get(0).get("status"))) throw new BusinessException("申请已提交或已通过审核");
            long agencyId=id(old.get(0),"id");
            db.update("UPDATE concert_agency SET name=?,license_no=?,contact_name=?,contact_phone=?,status='PENDING',review_note=NULL,reviewer_id=NULL,reviewed_at=NULL WHERE id=?",name,license,contact,phone,agencyId);
            return agencyId;
        }
        if(db.queryForObject("SELECT COUNT(*) FROM concert_agency WHERE license_no=?",Integer.class,license)>0) throw new BusinessException("该公司已申请入驻");
        return insert("INSERT INTO concert_agency(owner_id,name,license_no,contact_name,contact_phone) VALUES(?,?,?,?,?)",u.getId(),name,license,contact,phone);
    }
    @Transactional
    public void review(long agencyId,Review r,User u) {
        if(!admin(u)) throw new BusinessException(403,"仅管理员可以审核");
        Map<String,Object> a=agency(agencyId);
        if(!"PENDING".equals(a.get("status"))) throw new BusinessException("该申请已审核，请勿重复操作");
        String note=r.approved()?optional(r.note(),500):text(r.note(),500,"驳回原因");
        db.update("UPDATE concert_agency SET status=?,review_note=?,reviewer_id=?,reviewed_at=NOW() WHERE id=?",r.approved()?"APPROVED":"REJECTED",note,u.getId(),agencyId);
    }
    public List<Map<String,Object>> artists(User u) {
        String where=admin(u)?"1=1":"a.owner_id=? OR EXISTS(SELECT 1 FROM concert_artist_member am WHERE am.artist_id=t.id AND am.user_id=?)";
        Object[] args=admin(u)?new Object[]{}:new Object[]{u.getId(),u.getId()};
        List<Map<String,Object>> result=rows("SELECT t.*,a.name AS agencyName,a.owner_id AS ownerId,a.status AS agencyStatus FROM concert_artist t JOIN concert_agency a ON a.id=t.agency_id WHERE "+where+" ORDER BY t.id DESC",args);
        result.forEach(a -> a.put("members",rows("SELECT u.id,u.username FROM concert_artist_member m JOIN `user` u ON u.id=m.user_id WHERE m.artist_id=?",a.get("id"))));
        return result;
    }
    @Transactional
    public long createArtist(long agencyId,Artist r,User u) {
        Map<String,Object> a=agency(agencyId);
        if(!"APPROVED".equals(a.get("status")) || (!admin(u) && id(a,"owner_id")!=u.getId())) throw new BusinessException(403,"仅已入驻公司负责人可以维护艺人");
        return insert("INSERT INTO concert_artist(agency_id,name,introduction) VALUES(?,?,?)",agencyId,text(r.name(),100,"艺人名称"),optional(r.introduction(),2000));
    }
    @Transactional
    public void updateArtist(long artistId,Artist r,User u) {
        manageArtist(artistId,u,true);
        db.update("UPDATE concert_artist SET name=?,introduction=? WHERE id=?",text(r.name(),100,"艺人名称"),optional(r.introduction(),2000),artistId);
    }
    @Transactional
    public void grant(long artistId,Member r,User u) {
        manageArtist(artistId,u,true);
        Map<String,Object> member=one("SELECT id FROM `user` WHERE username=? AND status=1",text(r.username(),50,"团队账号"));
        db.update("INSERT IGNORE INTO concert_artist_member(artist_id,user_id) VALUES(?,?)",artistId,member.get("id"));
    }
    @Transactional
    public void revoke(long artistId,long userId,User u) {
        manageArtist(artistId,u,true);
        db.update("DELETE FROM concert_artist_member WHERE artist_id=? AND user_id=?",artistId,userId);
    }
    private static final String EVENT_SELECT="SELECT e.*,a.name AS artistName,g.name AS agencyName FROM concert_event e JOIN concert_artist a ON a.id=e.artist_id JOIN concert_agency g ON g.id=a.agency_id ";
    public List<Map<String,Object>> list(String keyword,String city) {
        String key=optional(keyword,100), place=optional(city,50);
        return rows(EVENT_SELECT+"WHERE e.status='PUBLISHED' AND g.status='APPROVED' AND (e.title LIKE ? OR a.name LIKE ?) AND EXISTS(SELECT 1 FROM concert_session s WHERE s.event_id=e.id AND s.status='OPEN' AND s.show_time>NOW() AND (?='' OR s.city=?)) ORDER BY e.id DESC LIMIT 100","%"+key+"%","%"+key+"%",place,place);
    }
    public Map<String,Object> detail(long eventId) {
        Map<String,Object> e=one(EVENT_SELECT+"WHERE e.id=? AND e.status='PUBLISHED' AND g.status='APPROVED'",eventId);
        e.put("sessions",sessions(eventId,true)); return e;
    }
    private List<Map<String,Object>> sessions(long eventId,boolean publicOnly) {
        List<Map<String,Object>> list=rows("SELECT id,event_id AS eventId,city,venue,show_time AS showTime,sale_start AS saleStart,sale_end AS saleEnd,status FROM concert_session WHERE event_id=? "+(publicOnly?"AND status='OPEN' AND show_time>NOW() ":"")+"ORDER BY show_time",eventId);
        list.forEach(s -> s.put("tiers",rows("SELECT id,session_id AS sessionId,name,price,capacity,remaining FROM concert_ticket_tier WHERE session_id=? ORDER BY price",s.get("id"))));
        return list;
    }
    public List<Map<String,Object>> workspace(User u) {
        String filter=admin(u)?"1=1":"g.owner_id=? OR EXISTS(SELECT 1 FROM concert_artist_member am WHERE am.artist_id=a.id AND am.user_id=?)";
        List<Map<String,Object>> list=rows(EVENT_SELECT+"WHERE "+filter+" ORDER BY e.id DESC",admin(u)?new Object[]{}:new Object[]{u.getId(),u.getId()});
        list.forEach(e -> e.put("sessions",sessions(id(e,"id"),false))); return list;
    }
    @Transactional
    public long createEvent(Event r,User u) {
        if(r.artistId()==null) throw new BusinessException("请选择艺人");
        manageArtist(r.artistId(),u,false);
        return insert("INSERT INTO concert_event(artist_id,title,description,poster_url) VALUES(?,?,?,?)",r.artistId(),text(r.title(),150,"演出名称"),optional(r.description(),10000),poster(r.posterUrl()));
    }
    private String poster(String value) {
        String url=optional(value,500);
        if(!url.isEmpty() && !url.startsWith("https://") && !url.startsWith("/posters/")) throw new BusinessException("海报请使用 HTTPS 地址或本地 /posters/ 图片");
        return url;
    }
    @Transactional
    public void updateEvent(long eventId,Event r,User u) {
        Map<String,Object> e=manageEvent(eventId,u);
        if(r.artistId()!=null && r.artistId()!=id(e,"artist_id")) throw new BusinessException("演出创建后不能更换所属艺人");
        db.update("UPDATE concert_event SET title=?,description=?,poster_url=? WHERE id=?",text(r.title(),150,"演出名称"),optional(r.description(),10000),poster(r.posterUrl()),eventId);
    }
    @Transactional
    public void eventStatus(long eventId,String status,User u) {
        manageEvent(eventId,u);
        if(!Set.of("DRAFT","PUBLISHED","CLOSED").contains(status==null?"":status)) throw new BusinessException("演出状态无效");
        if("PUBLISHED".equals(status) && db.queryForObject("SELECT COUNT(*) FROM concert_session s JOIN concert_ticket_tier t ON t.session_id=s.id WHERE s.event_id=? AND s.status='OPEN' AND s.show_time>NOW() AND s.sale_end>NOW()",Integer.class,eventId)==0)
            throw new BusinessException("发布前请配置未来场次和至少一个票档");
        db.update("UPDATE concert_event SET status=? WHERE id=?",status,eventId);
    }
    private void validateSession(Session r) {
        if(r.showTime()==null || r.saleStart()==null || r.saleEnd()==null || !r.showTime().isAfter(LocalDateTime.now()) || !r.saleStart().isBefore(r.saleEnd()) || r.saleEnd().isAfter(r.showTime())) throw new BusinessException("开场时间须在未来，且售票开始早于结束、结束不晚于开场");
        if(r.status()!=null && !Set.of("OPEN","CLOSED").contains(r.status())) throw new BusinessException("场次状态无效");
    }
    @Transactional
    public long createSession(long eventId,Session r,User u) {
        manageEvent(eventId,u); validateSession(r);
        return insert("INSERT INTO concert_session(event_id,city,venue,show_time,sale_start,sale_end,status) VALUES(?,?,?,?,?,?,?)",eventId,text(r.city(),50,"城市"),text(r.venue(),150,"场馆"),r.showTime(),r.saleStart(),r.saleEnd(),r.status()==null?"OPEN":r.status());
    }
    @Transactional
    public void updateSession(long sessionId,Session r,User u) {
        Map<String,Object> s=manageSession(sessionId,u); validateSession(r);
        if(db.queryForObject("SELECT COUNT(*) FROM orders WHERE concert_session_id=?",Integer.class,sessionId)>0 && (!r.showTime().equals(s.get("show_time")) || !Objects.equals(r.city(),s.get("city")) || !Objects.equals(r.venue(),s.get("venue"))))
            throw new BusinessException("已有订单的场次不能更改时间、城市或场馆");
        db.update("UPDATE concert_session SET city=?,venue=?,show_time=?,sale_start=?,sale_end=?,status=? WHERE id=?",text(r.city(),50,"城市"),text(r.venue(),150,"场馆"),r.showTime(),r.saleStart(),r.saleEnd(),r.status()==null?"OPEN":r.status(),sessionId);
    }
    private void validateTier(Tier r) {
        if(r.price()==null || r.price().signum()<=0 || r.price().scale()>2 || r.price().compareTo(new BigDecimal("100000"))>0 || r.capacity()==null || r.capacity()<1 || r.capacity()>1000000) throw new BusinessException("票价须为正数且最多两位小数，库存须为1至1000000的整数");
    }
    @Transactional
    public long createTier(long sessionId,Tier r,User u) {
        manageSession(sessionId,u); validateTier(r);
        return insert("INSERT INTO concert_ticket_tier(session_id,name,price,capacity,remaining) VALUES(?,?,?,?,?)",sessionId,text(r.name(),60,"票档名称"),r.price(),r.capacity(),r.capacity());
    }
    @Transactional
    public void updateTier(long tierId,Tier r,User u) {
        Map<String,Object> old=one("SELECT * FROM concert_ticket_tier WHERE id=?",tierId);
        manageSession(id(old,"session_id"),u); validateTier(r);
        old=one("SELECT * FROM concert_ticket_tier WHERE id=? FOR UPDATE",tierId);
        int used=((Number)old.get("capacity")).intValue()-((Number)old.get("remaining")).intValue();
        if(r.capacity()<used) throw new BusinessException("总库存不能小于已售及预占数量");
        if(db.queryForObject("SELECT COUNT(*) FROM orders WHERE ticket_tier_id=?",Integer.class,tierId)>0 && (!r.name().trim().equals(old.get("name")) || r.price().compareTo((BigDecimal)old.get("price"))!=0)) throw new BusinessException("已有订单的票档不能修改名称和票价");
        db.update("UPDATE concert_ticket_tier SET name=?,price=?,capacity=?,remaining=? WHERE id=?",text(r.name(),60,"票档名称"),r.price(),r.capacity(),r.capacity()-used,tierId);
    }
}
