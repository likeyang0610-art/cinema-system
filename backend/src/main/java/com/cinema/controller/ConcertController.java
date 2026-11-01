package com.cinema.controller;

import com.cinema.common.BusinessException;
import com.cinema.common.Result;
import com.cinema.dto.ConcertRequests.*;
import com.cinema.entity.User;
import com.cinema.service.AuthService;
import com.cinema.service.ConcertService;
import org.springframework.web.bind.annotation.*;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/concerts")
public class ConcertController {
    private final ConcertService service;
    private final AuthService auth;
    public ConcertController(ConcertService service,AuthService auth) { this.service=service; this.auth=auth; }
    private User user(String token) {
        if(token!=null && token.startsWith("Bearer ")) token=token.substring(7);
        User user=auth.getUser(token);
        if(user==null || user.getStatus()==null || user.getStatus()!=1) throw new BusinessException(401,"请先登录有效账号");
        return user;
    }
    @GetMapping
    public Result<List<Map<String,Object>>> list(@RequestParam(required=false) String keyword,@RequestParam(required=false) String city) { return Result.ok(service.list(keyword,city)); }
    @GetMapping("/{id}")
    public Result<Map<String,Object>> detail(@PathVariable long id) { return Result.ok(service.detail(id)); }
    @GetMapping("/workspace/agencies")
    public Result<List<Map<String,Object>>> agencies(@RequestHeader(value="Authorization",required=false) String token) { return Result.ok(service.agencies(user(token))); }
    @PostMapping("/workspace/agencies")
    public Result<Long> apply(@RequestBody Agency r,@RequestHeader(value="Authorization",required=false) String token) { return Result.ok(service.apply(r,user(token))); }
    @PostMapping("/workspace/agencies/{id}/review")
    public Result<Void> review(@PathVariable long id,@RequestBody Review r,@RequestHeader(value="Authorization",required=false) String token) { service.review(id,r,user(token)); return Result.ok(); }
    @GetMapping("/workspace/artists")
    public Result<List<Map<String,Object>>> artists(@RequestHeader(value="Authorization",required=false) String token) { return Result.ok(service.artists(user(token))); }
    @PostMapping("/workspace/agencies/{id}/artists")
    public Result<Long> artist(@PathVariable long id,@RequestBody Artist r,@RequestHeader(value="Authorization",required=false) String token) { return Result.ok(service.createArtist(id,r,user(token))); }
    @PutMapping("/workspace/artists/{id}")
    public Result<Void> artistUpdate(@PathVariable long id,@RequestBody Artist r,@RequestHeader(value="Authorization",required=false) String token) { service.updateArtist(id,r,user(token)); return Result.ok(); }
    @PostMapping("/workspace/artists/{id}/members")
    public Result<Void> grant(@PathVariable long id,@RequestBody Member r,@RequestHeader(value="Authorization",required=false) String token) { service.grant(id,r,user(token)); return Result.ok(); }
    @DeleteMapping("/workspace/artists/{id}/members/{userId}")
    public Result<Void> revoke(@PathVariable long id,@PathVariable long userId,@RequestHeader(value="Authorization",required=false) String token) { service.revoke(id,userId,user(token)); return Result.ok(); }
    @GetMapping("/workspace/events")
    public Result<List<Map<String,Object>>> events(@RequestHeader(value="Authorization",required=false) String token) { return Result.ok(service.workspace(user(token))); }
    @PostMapping("/workspace/events")
    public Result<Long> event(@RequestBody Event r,@RequestHeader(value="Authorization",required=false) String token) { return Result.ok(service.createEvent(r,user(token))); }
    @PutMapping("/workspace/events/{id}")
    public Result<Void> eventUpdate(@PathVariable long id,@RequestBody Event r,@RequestHeader(value="Authorization",required=false) String token) { service.updateEvent(id,r,user(token)); return Result.ok(); }
    @PostMapping("/workspace/events/{id}/status")
    public Result<Void> status(@PathVariable long id,@RequestBody Status r,@RequestHeader(value="Authorization",required=false) String token) { service.eventStatus(id,r.status(),user(token)); return Result.ok(); }
    @PostMapping("/workspace/events/{id}/sessions")
    public Result<Long> session(@PathVariable long id,@RequestBody Session r,@RequestHeader(value="Authorization",required=false) String token) { return Result.ok(service.createSession(id,r,user(token))); }
    @PutMapping("/workspace/sessions/{id}")
    public Result<Void> sessionUpdate(@PathVariable long id,@RequestBody Session r,@RequestHeader(value="Authorization",required=false) String token) { service.updateSession(id,r,user(token)); return Result.ok(); }
    @PostMapping("/workspace/sessions/{id}/tiers")
    public Result<Long> tier(@PathVariable long id,@RequestBody Tier r,@RequestHeader(value="Authorization",required=false) String token) { return Result.ok(service.createTier(id,r,user(token))); }
    @PutMapping("/workspace/tiers/{id}")
    public Result<Void> tierUpdate(@PathVariable long id,@RequestBody Tier r,@RequestHeader(value="Authorization",required=false) String token) { service.updateTier(id,r,user(token)); return Result.ok(); }
}
