import { apiClient, unwrapApi } from '../../core/apiClient';

/** A1 - đăng nhập admin: dùng lại luồng SĐT + OTP mock của app thường (H5/H7). */
export const authApi = {
  login: (phone) =>
    unwrapApi(() => apiClient.post('/api/auth/login', { phone })),

  verifyOtp: (pendingToken, code) =>
    unwrapApi(() =>
      apiClient.post('/api/auth/verify-otp', { pendingToken, code }),
    ),
};
