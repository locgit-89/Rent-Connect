import { apiClient, unwrapApi } from '../../core/apiClient';

/** A8 - quản lý hợp đồng toàn hệ thống. */
export const contractsApi = {
  search: (params) => unwrapApi(() => apiClient.get('/api/admin/contracts', { params })),
};
