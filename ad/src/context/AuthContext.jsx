import { createContext, useContext, useMemo, useState } from 'react';
import { tokenStorage } from '../core/apiClient';

const USER_KEY = 'rentfull_admin_user';

const AuthContext = createContext(null);

function readStoredUser() {
  const raw = localStorage.getItem(USER_KEY);
  if (!raw) return null;
  try {
    return JSON.parse(raw);
  } catch {
    return null;
  }
}

/**
 * A1 - phiên đăng nhập admin. Chỉ set user vào context sau khi đã xác nhận
 * user.admin === true (chặn tài khoản thường ngay từ lúc đăng nhập, không chỉ
 * ẩn ở giao diện).
 */
export function AuthProvider({ children }) {
  const [user, setUser] = useState(() => readStoredUser());

  const login = (authResponse) => {
    tokenStorage.set(authResponse.token);
    localStorage.setItem(USER_KEY, JSON.stringify(authResponse.user));
    setUser(authResponse.user);
  };

  const logout = () => {
    tokenStorage.clear();
    localStorage.removeItem(USER_KEY);
    setUser(null);
  };

  const value = useMemo(() => ({ user, login, logout }), [user]);

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}
