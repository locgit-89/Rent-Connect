import { apiClient, unwrapApi } from '../../core/apiClient';

/** A4 - quản lý toàn bộ phòng trên hệ thống. */
export const roomsApi = {
  search: (params) => unwrapApi(() => apiClient.get('/api/admin/rooms', { params })),
  detail: (id) => unwrapApi(() => apiClient.get(`/api/admin/rooms/${id}`)),
  remove: (id) => unwrapApi(() => apiClient.delete(`/api/admin/rooms/${id}`)),
  // yêu cầu 3 (2026-07-15) - popup thông tin phòng dùng chung ở trang Báo cáo
  // phòng / Xét duyệt phòng.
  notify: (id, content) => unwrapApi(() => apiClient.post(`/api/admin/rooms/${id}/notify`, { content })),
  hide: (id, content) => unwrapApi(() => apiClient.post(`/api/admin/rooms/${id}/hide`, { content })),
  approve: (id) => unwrapApi(() => apiClient.post(`/api/admin/rooms/${id}/approve`)),
  pendingReview: () => unwrapApi(() => apiClient.get('/api/admin/rooms/pending-review')),
  // yêu cầu 6 - gửi tin nhắn thật (hiện "Hệ thống") + vô hiệu hóa vĩnh viễn.
  disable: (id, content) => unwrapApi(() => apiClient.post(`/api/admin/rooms/${id}/disable`, { content })),
};
