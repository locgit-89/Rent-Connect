import { Navigate, Outlet } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';

/** Chặn truy cập mọi route quản trị nếu chưa đăng nhập (khớp A1: chỉ user.admin
 * mới từng được set vào context, xem AuthContext.login). */
export default function ProtectedRoute() {
  const { user } = useAuth();
  if (!user) return <Navigate to="/login" replace />;
  return <Outlet />;
}
