import { apiClient, unwrapApi } from '../../core/apiClient';

/** A9 - nhật ký xử lý của admin. */
export const auditLogApi = {
  list: () => unwrapApi(() => apiClient.get('/api/admin/audit-logs')),
};
