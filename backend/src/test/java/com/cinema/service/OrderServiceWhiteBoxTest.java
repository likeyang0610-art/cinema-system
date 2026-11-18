package com.cinema.service;

import com.cinema.common.BusinessException;
import com.cinema.dto.OrderCreateRequest;
import com.cinema.dto.PaymentRequest;
import com.cinema.entity.*;
import com.cinema.mapper.*;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DuplicateKeyException;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class OrderServiceWhiteBoxTest {
    ConcertService concert;
    OrderMapper orders;
    OrderItemMapper items;
    SessionMapper sessions;
    SeatMapper seats;
    UserMapper users;
    CouponMapper coupons;
    WalletTransactionMapper ledger;
    SeatReservationMapper reservations;
    MovieDailySalesSummaryMapper summary;
    OrderService service;
    Session session;
    User user;
    @BeforeEach void setup() {
        concert=mock(ConcertService.class); orders=mock(OrderMapper.class); items=mock(OrderItemMapper.class);
        sessions=mock(SessionMapper.class); seats=mock(SeatMapper.class); users=mock(UserMapper.class);
        coupons=mock(CouponMapper.class); ledger=mock(WalletTransactionMapper.class);
        reservations=mock(SeatReservationMapper.class); summary=mock(MovieDailySalesSummaryMapper.class);
        service=new OrderService(concert,orders,items,sessions,seats,users,coupons,ledger,reservations,summary);
        user=new User();user.setId(1L);user.setBalance(new BigDecimal("100"));
        session=new Session();session.setId(2L);session.setHallId(3L);session.setMovieId(4L);
        session.setShowTime(LocalDateTime.now().plusDays(1));session.setStatus(1);session.setPrice(new BigDecimal("50"));
    }
    OrderCreateRequest request(List<Long> ids) { var r=new OrderCreateRequest();r.setUserId(1L);r.setSessionId(2L);r.setSeatIds(ids);return r; }
    void movieSetup() { when(users.selectById(1L)).thenReturn(user);when(sessions.selectById(2L)).thenReturn(session); }
    Order pending() {
        Order o=new Order();o.setId(5L);o.setUserId(1L);o.setSessionId(2L);o.setOrderType("MOVIE");o.setStatus(0);
        o.setOriginalPrice(new BigDecimal("50"));o.setTotalPrice(new BigDecimal("50"));o.setCreateTime(LocalDateTime.now());o.setExpireTime(LocalDateTime.now().plusMinutes(15));
        when(orders.selectForUpdate(5L)).thenReturn(o);when(orders.selectById(5L)).thenReturn(o);when(sessions.selectById(2L)).thenReturn(session);return o;
    }
    PaymentRequest payment(String method,Long coupon) {var r=new PaymentRequest();r.setPaymentMethod(method);r.setCouponId(coupon);return r;}
    Coupon coupon() {var c=new Coupon();c.setId(7L);c.setUserId(1L);c.setStatus(0);c.setCouponType("CASH");c.setAmount(new BigDecimal("10"));c.setMinAmount(new BigDecimal("30"));c.setExpireTime(LocalDate.now().plusDays(1));when(coupons.selectForUpdate(7L)).thenReturn(c);return c;}
    @Test void rejectsEmptySeatsBeforeAnyWrite() {assertThrows(BusinessException.class,()->service.create(request(List.of())));verifyNoInteractions(orders,reservations,items);}
    @Test void rejectsDuplicateSeatsBeforeAnyWrite() {assertThrows(BusinessException.class,()->service.create(request(List.of(1L,1L))));verifyNoInteractions(orders,reservations,items);}
    @Test void rejectsMissingParameters() {var r=request(List.of(1L));r.setSessionId(null);assertThrows(BusinessException.class,()->service.create(r));verifyNoInteractions(orders);}
    @Test void rejectsMissingUser() {assertThrows(BusinessException.class,()->service.create(request(List.of(1L))));verifyNoInteractions(orders);}
    @Test void rejectsStoppedSession() {movieSetup();session.setStatus(0);assertThrows(BusinessException.class,()->service.create(request(List.of(1L))));verifyNoInteractions(orders);}
    @Test void rejectsStartedSession() {movieSetup();session.setShowTime(LocalDateTime.now().minusSeconds(1));assertThrows(BusinessException.class,()->service.create(request(List.of(1L))));verifyNoInteractions(orders);}
    @Test void rejectsSeatFromAnotherHall() {movieSetup();Seat s=new Seat();s.setId(1L);s.setHallId(999L);when(seats.selectBatchIds(any())).thenReturn(List.of(s));assertThrows(BusinessException.class,()->service.create(request(List.of(1L))));verifyNoInteractions(orders);}
    @Test void uniqueReservationConflictStopsOrderItems() {movieSetup();Seat s=new Seat();s.setId(1L);s.setHallId(3L);when(seats.selectBatchIds(any())).thenReturn(List.of(s));when(reservations.batchInsert(anyList())).thenThrow(new DuplicateKeyException("conflict"));assertThrows(BusinessException.class,()->service.create(request(List.of(1L))));verify(items,never()).batchInsert(anyList());}
    @Test void successfulMovieOrderSetsServerPriceAndExpiry() {movieSetup();Seat s=new Seat();s.setId(1L);s.setHallId(3L);when(seats.selectBatchIds(any())).thenReturn(List.of(s));Order o=service.create(request(List.of(1L)));assertEquals(new BigDecimal("50.00"),o.getTotalPrice());assertEquals("MOVIE",o.getOrderType());assertEquals(1,o.getQuantity());assertTrue(o.getExpireTime().isAfter(o.getCreateTime()));verify(reservations).batchInsert(anyList());verify(items).batchInsert(anyList());}
    @Test void concertOrdersDispatchBeforeMovieSeatValidation() {var r=request(null);r.setOrderType("CONCERT");Order o=new Order();when(concert.createOrder(r)).thenReturn(o);assertSame(o,service.create(r));verifyNoInteractions(reservations,seats);}
    @Test void unknownOrderTypeRejected() {var r=request(List.of(1L));r.setOrderType("OTHER");assertThrows(BusinessException.class,()->service.create(r));}
    @Test void payChecksOwnershipBeforeWallet() {pending();assertThrows(BusinessException.class,()->service.pay(5L,99L,payment("WALLET",null)));verifyNoInteractions(ledger,users);}
    @Test void payRejectsAlreadyPaid() {pending().setStatus(1);assertThrows(BusinessException.class,()->service.pay(5L,1L,payment("WALLET",null)));verifyNoInteractions(ledger);}
    @Test void payRejectsExpiryBeforeDebiting() {pending().setExpireTime(LocalDateTime.now().minusSeconds(1));assertThrows(BusinessException.class,()->service.pay(5L,1L,payment("WALLET",null)));verifyNoInteractions(ledger);}
    @Test void payRejectsUnknownChannel() {pending();assertThrows(BusinessException.class,()->service.pay(5L,1L,payment("OTHER",null)));verifyNoInteractions(ledger);}
    @Test void payRejectsForeignCoupon() {pending();coupon().setUserId(99L);assertThrows(BusinessException.class,()->service.pay(5L,1L,payment("WALLET",7L)));verifyNoInteractions(ledger);}
    @Test void payRejectsExpiredCoupon() {pending();coupon().setExpireTime(LocalDate.now().minusDays(1));assertThrows(BusinessException.class,()->service.pay(5L,1L,payment("WALLET",7L)));verifyNoInteractions(ledger);}
    @Test void payRejectsCouponBelowThreshold() {pending();coupon().setMinAmount(new BigDecimal("60"));assertThrows(BusinessException.class,()->service.pay(5L,1L,payment("WALLET",7L)));verifyNoInteractions(ledger);}
    @Test void walletFailureDoesNotConsumeCouponOrWriteLedger() {pending();coupon();user.setBalance(BigDecimal.ONE);when(users.selectForUpdate(1L)).thenReturn(user);assertThrows(BusinessException.class,()->service.pay(5L,1L,payment("WALLET",7L)));verify(coupons,never()).updateById(any(Coupon.class));verifyNoInteractions(ledger);}
    @Test void cashCouponAndWalletShareExactAmount() {Order o=pending();Coupon c=coupon();when(users.selectForUpdate(1L)).thenReturn(user);service.pay(5L,1L,payment("WALLET",7L));assertEquals(new BigDecimal("40.00"),o.getTotalPrice());assertEquals(new BigDecimal("60.00"),user.getBalance());assertEquals(1,c.getStatus());verify(ledger).insert(any(WalletTransaction.class));}
    @Test void discountCouponRoundsHalfUp() {Order o=pending();Coupon c=coupon();c.setCouponType("DISCOUNT");c.setDiscountRate(new BigDecimal("0.8533"));service.pay(5L,1L,payment("ALIPAY",7L));assertEquals(new BigDecimal("42.67"),o.getTotalPrice());verifyNoInteractions(ledger);}
    @Test void couponCannotProduceNegativePayment() {Order o=pending();coupon().setAmount(new BigDecimal("100"));service.pay(5L,1L,payment("ALIPAY",7L));assertEquals(new BigDecimal("0.00"),o.getTotalPrice());}
    @Test void concertPaymentBypassesMovieSummary() {Order o=pending();o.setOrderType("CONCERT");o.setConcertSessionId(10L);service.pay(5L,1L,payment("ALIPAY",null));verify(concert).ensureBeforeShow(o);verifyNoInteractions(summary,ledger);}
    @Test void concertCancellationReleasesExactlyOnce() {Order o=pending();o.setOrderType("CONCERT");service.cancel(5L,1L);assertEquals(2,o.getStatus());verify(concert).release(o);assertThrows(BusinessException.class,()->service.cancel(5L,1L));verify(concert,times(1)).release(o);}
    @Test void concertRefundUsesSharedWalletAndReleasesStock() {Order o=pending();o.setOrderType("CONCERT");o.setStatus(1);o.setPaymentMethod("WALLET");when(users.selectForUpdate(1L)).thenReturn(user);service.refund(5L,1L);assertEquals(new BigDecimal("150"),user.getBalance());assertEquals(3,o.getStatus());verify(concert).release(o);verifyNoInteractions(summary);}
    @Test void concertPartialRefundCannotTouchInventory() {Order o=pending();o.setOrderType("CONCERT");o.setStatus(1);assertThrows(BusinessException.class,()->service.refundItems(5L,1L,List.of(1L)));verify(concert,never()).release(any());verifyNoInteractions(items);}
}
