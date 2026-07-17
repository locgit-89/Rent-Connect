import { apiClient, unwrapApi } from '../../core/apiClient';

/** A2 - Dashboard tổng quan. */
export const statsApi = {
  get: () => unwrapApi(() => apiClient.get('/api/admin/stats')),
};
