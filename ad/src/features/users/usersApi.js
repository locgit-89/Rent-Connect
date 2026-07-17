import { apiClient, unwrapApi } from '../../core/apiClient';

/** A3/A7 - quản lý người dùng toàn hệ thống. */
export const usersApi = {
  search: (query) =>
    unwrapApi(() =>
      apiClient.get('/api/admin/users', { params: { query: query || undefined } }),
    ),
  detail: (id) => unwrapApi(() => apiClient.get(`/api/admin/users/${id}`)),
  lock: (id) => unwrapApi(() => apiClient.post(`/api/admin/users/${id}/lock`)),
  unlock: (id) => unwrapApi(() => apiClient.post(`/api/admin/users/${id}/unlock`)),
  remove: (id) => unwrapApi(() => apiClient.delete(`/api/admin/users/${id}`)),
  warn: (id, content) =>
    unwrapApi(() => apiClient.post(`/api/admin/users/${id}/warn`, { content })),
};
