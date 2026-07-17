import axios from 'axios';

// Địa chỉ backend Spring Boot - đổi trong file .env (VITE_API_BASE_URL) nếu
// backend chạy ở máy/cổng khác.
export const API_BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8080';

const TOKEN_KEY = 'rentfull_admin_token';

export const tokenStorage = {
  get: () => localStorage.getItem(TOKEN_KEY),
  set: (token) => localStorage.setItem(TOKEN_KEY, token),
  clear: () => localStorage.removeItem(TOKEN_KEY),
};

export const apiClient = axios.create({
  baseURL: API_BASE_URL,
  timeout: 15000,
});

/**
 * Anh phong that (upload qua FileStorageService) la duong dan tuong doi
 * ("/uploads/...") can noi voi API_BASE_URL, nhung du lieu seed demo dung
 * URL tuyet doi (vd https://picsum.photos/...) - noi thang API_BASE_URL vao
 * truoc URL tuyet doi tao ra chuoi hong ("http://localhost:8080https://...")
 * khien anh khong hien thi duoc. Dung ham nay o moi cho hien thi anh phong/
 * ho so thay vi tu ghep chuoi.
 */
export function resolveImageUrl(url) {
  if (!url) return url;
  return /^https?:\/\//i.test(url) ? url : `${API_BASE_URL}${url}`;
}

apiClient.interceptors.request.use((config) => {
  const token = tokenStorage.get();
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

/** Lỗi nghiệp vụ trả về từ backend (ApiResponse.error trong GlobalExceptionHandler). */
export class ApiError extends Error {
  constructor(message, statusCode) {
    super(message);
    this.statusCode = statusCode;
  }
}

/**
 * Bóc gói ApiResponse{success,message,data} của backend, ném ApiError khi
 * thất bại - tương đương hàm unwrapApi ở app Flutter (fe/lib/core/api_client.dart).
 */
export async function unwrapApi(request) {
  try {
    const res = await request();
    const body = res.data;
    if (body?.success === true) {
      return body.data;
    }
    throw new ApiError(body?.message || 'Unknown error');
  } catch (err) {
    if (err instanceof ApiError) throw err;
    const data = err.response?.data;
    const statusCode = err.response?.status;
    if (data?.message) {
      throw new ApiError(data.message, statusCode);
    }
    throw new ApiError('Could not connect to the server', statusCode);
  }
}
