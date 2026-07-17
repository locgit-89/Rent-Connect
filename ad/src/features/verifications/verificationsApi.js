import { apiClient, unwrapApi } from '../../core/apiClient';

/** yêu cầu 1 (2026-07-15) - quản lý hồ sơ xác thực chủ nhà (mock eKYC). */
export const verificationsApi = {
  list: (status) => unwrapApi(() => apiClient.get('/api/admin/owner-verifications', { params: { status } })),
};
