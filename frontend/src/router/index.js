import { createRouter, createWebHistory } from 'vue-router'
import { useUserStore } from '../stores/user'

const routes = [
  { path: '/concerts', component: () => import('../views/ConcertCatalog.vue') },
  { path: '/concerts/manage', component: () => import('../views/ConcertManage.vue') },
  { path: '/concerts/:id', component: () => import('../views/ConcertDetail.vue') },
  { path: '/', component: () => import('../views/Home.vue') },
  { path: '/movies', component: () => import('../views/MovieCatalog.vue') },
  { path: '/login', component: () => import('../views/Login.vue') },
  { path: '/register', component: () => import('../views/Register.vue') },
  { path: '/movie/:id', component: () => import('../views/MovieDetail.vue') },
  { path: '/movie/:id/cinemas', component: () => import('../views/CinemaSelection.vue') },
  { path: '/movie/:movieId/cinema/:cinemaId/sessions', component: () => import('../views/CinemaSessions.vue') },
  { path: '/booking/:sessionId', component: () => import('../views/Booking.vue') },
  { path: '/orders', component: () => import('../views/MyOrders.vue') },
  { path: '/favorites', component: () => import('../views/FavoriteMovies.vue') },
  { path: '/profile', component: () => import('../views/UserCenter.vue') },
  { path: '/admin', component: () => import('../views/Admin.vue') }
]

const router = createRouter({
  history: createWebHistory(),
  routes
})

router.beforeEach((to) => {
  if (['/profile', '/favorites', '/concerts/manage'].includes(to.path) && !useUserStore().isLogin) {
    return { path: '/login', query: { redirect: to.fullPath } }
  }
  if (to.path === '/admin' && !useUserStore().isAdmin) {
    return { path: '/login', query: { role: 'admin', redirect: '/admin' } }
  }
  if (to.path === '/orders' && useUserStore().isAdmin) return '/'
})

export default router
