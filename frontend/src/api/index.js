import axios from 'axios'

const api = axios.create({ baseURL: '/api', timeout: 20000 })

api.interceptors.request.use(config => {
  const token = localStorage.getItem('token')
  if (token) config.headers.Authorization = 'Bearer ' + token
  return config
})

export const authApi = {
  login: data => api.post('/auth/login', data),
  register: data => api.post('/auth/register', data),
  me: () => api.get('/auth/me')
}
export const accountApi = {
  profile: () => api.get('/account/profile'),
  updateProfile: data => api.put('/account/profile', data),
  wallet: (page, size) => api.get('/account/wallet', { params: { page: page || 1, size: size || 10 } }),
  recharge: (amount, paymentMethod) => api.post('/account/wallet/recharge', { amount, paymentMethod }),
  favorites: () => api.get('/account/favorites'),
  addFavorite: movieId => api.post(`/account/favorites/${movieId}`),
  removeFavorite: movieId => api.delete(`/account/favorites/${movieId}`),
  tasks: () => api.get('/account/tasks'),
  completeTask: id => api.post(`/account/tasks/${id}/complete`),
  uploadAvatar: file => {
    const form = new FormData()
    form.append('file', file)
    return api.post('/files/avatars', form, { headers: { 'Content-Type': 'multipart/form-data' } })
  },
  removeAvatar: () => api.delete('/files/avatars/current')
}
export const movieApi = {
  list: (keyword, status) => api.get('/movies', { params: { keyword: keyword || '', status } }),
  detail: id => api.get('/movies/' + id),
  reviews: (id, page, size) => api.get(`/movies/${id}/reviews`, { params: { page, size } }),
  createReview: (id, data) => api.post(`/movies/${id}/reviews`, data),
  cinemas: (movieId, city) => api.get(`/movies/${movieId}/cinemas`, { params: { city } }),
  sessions: (movieId, cinemaId) => api.get(`/movies/${movieId}/sessions`, { params: { cinemaId } })
}
export const cinemaApi = {
  cities: () => api.get('/cinemas/cities')
}
export const sessionApi = {
  seats: id => api.get(`/sessions/${id}/seats`)
}
export const orderApi = {
  create: data => api.post('/orders', data),
  my: () => api.get('/orders/my'),
  pay: (id, data) => api.post(`/orders/${id}/pay`, data || {}),
  cancel: id => api.post(`/orders/${id}/cancel`),
  refund: id => api.post(`/orders/${id}/refund`),
  refundItems: (id, itemIds) => api.post(`/orders/${id}/refund-items`, { itemIds })
}
export const adminApi = {
  movies: (page, size) => api.get('/admin/movies', { params: { page: page || 1, size: size || 30 } }),
  movieOptions: () => api.get('/admin/movies/options'),
  halls: () => api.get('/admin/halls'),
  cinemas: city => api.get('/admin/cinemas', { params: { city } }),
  createCinema: data => api.post('/admin/cinemas', data),
  updateCinema: (id, data) => api.put(`/admin/cinemas/${id}`, data),
  deleteCinema: id => api.delete(`/admin/cinemas/${id}`),
  createHall: data => api.post('/admin/halls', data),
  updateHall: (id, data) => api.put(`/admin/halls/${id}`, data),
  deleteHall: id => api.delete(`/admin/halls/${id}`),
  saveMovie: data => api.post('/admin/movies', data),
  uploadMoviePoster: file => {
    const form = new FormData()
    form.append('file', file)
    return api.post('/admin/movies/posters', form, { headers: { 'Content-Type': 'multipart/form-data' } })
  },
  deleteMovie: id => api.delete('/admin/movies/' + id),
  createSession: data => api.post('/admin/sessions', data),
  importSessions: (file, city) => {
    const form = new FormData()
    form.append('file', file)
    form.append('city', city)
    return api.post('/admin/sessions/import', form, { headers: { 'Content-Type': 'multipart/form-data' } })
  },
  orders: (page, size) => api.get('/admin/orders', { params: { page: page || 1, size: size || 20 } }),
  sessions: (page, size, movieId, hallId, city, cinemaId) => api.get('/admin/sessions', {
    params: { page: page || 1, size: size || 30, movieId: movieId || undefined, hallId: hallId || undefined, city: city || undefined, cinemaId: cinemaId || undefined }
  }),
  tasks: () => api.get('/admin/tasks'),
  createTask: data => api.post('/admin/tasks', data),
  updateTask: (id, data) => api.put(`/admin/tasks/${id}`, data),
  resetTask: (id, data) => api.put(`/admin/tasks/${id}/reset`, data),
  deleteTask: id => api.delete(`/admin/tasks/${id}`),
  setTaskStatus: (id, status) => api.put(`/admin/tasks/${id}/status`, { status })
}
export const statsApi = {
  boxOffice: (from, to, dimension, movieId) => api.get('/stats/box-office', { params: { from: from || undefined, to: to || undefined, dimension: dimension || 'time', movieId: movieId || undefined } }),
  movieRank: (from, to, dimension, movieId) => api.get('/stats/movie-rank', { params: { from: from || undefined, to: to || undefined, dimension: dimension || 'time', movieId: movieId || undefined } }),
  occupancy: (from, to, movieId) => api.get('/stats/occupancy', { params: { from: from || undefined, to: to || undefined, movieId: movieId || undefined } }),
  hourly: (from, to, movieId) => api.get('/stats/hourly', { params: { from: from || undefined, to: to || undefined, movieId: movieId || undefined } }),
  audience: movieId => api.get('/stats/audience', { params: { movieId: movieId || undefined } }),
  heat: (from, to, movieId) => api.get('/stats/heat', { params: { from: from || undefined, to: to || undefined, movieId: movieId || undefined } }),
  todaySummary: () => api.get('/stats/today-summary')
}
export default api
