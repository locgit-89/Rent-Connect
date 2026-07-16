import { apiClient, unwrapApi } from '../../core/apiClient';

/**
 * Cong cu bao tri thu cong - don file upload mo coi va an anh CCCD that
 * truoc khi chia se/nop du an. Chi admin goi duoc (nam duoi /api/admin/**).
 */
export const maintenanceApi = {
  cleanupUploads: () => unwrapApi(() => apiClient.post('/api/admin/maintenance/cleanup-uploads')),
  redactIdPhotos: () => unwrapApi(() => apiClient.post('/api/admin/maintenance/redact-id-photos')),
};
