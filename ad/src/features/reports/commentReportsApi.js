import { apiClient, unwrapApi } from '../../core/apiClient';

/** A6 - duyệt báo cáo vi phạm bình luận. */
export const commentReportsApi = {
  list: () => unwrapApi(() => apiClient.get('/api/admin/comment-reports')),
  resolve: (id, approve) =>
    unwrapApi(() => apiClient.post(`/api/admin/comment-reports/${id}/resolve`, { approve })),
};
