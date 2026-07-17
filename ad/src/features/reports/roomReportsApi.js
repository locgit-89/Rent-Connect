import { apiClient, unwrapApi } from '../../core/apiClient';

/** A5 - duyệt báo cáo vi phạm phòng. */
export const roomReportsApi = {
  list: () => unwrapApi(() => apiClient.get('/api/admin/room-reports')),
  resolve: (id, approve) =>
    unwrapApi(() => apiClient.post(`/api/admin/room-reports/${id}/resolve`, { approve })),
};
