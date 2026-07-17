import { apiClient, unwrapApi } from '../../core/apiClient';

/** 2026-07-16 - danh sách khiếu nại chủ nhà gửi phản hồi lại thông báo của admin. */
export const roomAppealsApi = {
  list: () => unwrapApi(() => apiClient.get('/api/admin/rooms/appeals')),
};
