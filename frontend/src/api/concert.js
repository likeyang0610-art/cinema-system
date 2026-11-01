import axios from 'axios'

const client = axios.create({ baseURL: '/api/concerts', timeout: 20000 })
client.interceptors.request.use(config => {
  const token = localStorage.getItem('token')
  if (token) config.headers.Authorization = `Bearer ${token}`
  return config
})
client.interceptors.response.use(response => {
  if (response.data.code !== 200) throw new Error(response.data.message || '操作失败')
  return response.data.data
})
export const concertApi = {
  list: params => client.get('', { params }),
  detail: id => client.get(`/${id}`),
  agencies: () => client.get('/workspace/agencies'),
  apply: data => client.post('/workspace/agencies', data),
  review: (id, data) => client.post(`/workspace/agencies/${id}/review`, data),
  artists: () => client.get('/workspace/artists'),
  createArtist: (id, data) => client.post(`/workspace/agencies/${id}/artists`, data),
  updateArtist: (id, data) => client.put(`/workspace/artists/${id}`, data),
  grant: (id, username) => client.post(`/workspace/artists/${id}/members`, { username }),
  revoke: (id, userId) => client.delete(`/workspace/artists/${id}/members/${userId}`),
  events: () => client.get('/workspace/events'),
  createEvent: data => client.post('/workspace/events', data),
  updateEvent: (id, data) => client.put(`/workspace/events/${id}`, data),
  status: (id, status) => client.post(`/workspace/events/${id}/status`, { status }),
  createSession: (id, data) => client.post(`/workspace/events/${id}/sessions`, data),
  updateSession: (id, data) => client.put(`/workspace/sessions/${id}`, data),
  createTier: (id, data) => client.post(`/workspace/sessions/${id}/tiers`, data),
  updateTier: (id, data) => client.put(`/workspace/tiers/${id}`, data)
}
