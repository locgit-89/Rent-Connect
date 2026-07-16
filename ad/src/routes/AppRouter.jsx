import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import ProtectedRoute from './ProtectedRoute';
import AdminLayout from '../layouts/AdminLayout';
import LoginPage from '../features/auth/LoginPage';
import DashboardPage from '../features/dashboard/DashboardPage';
import UsersPage from '../features/users/UsersPage';
import RoomsPage from '../features/rooms/RoomsPage';
import RoomReportsPage from '../features/reports/RoomReportsPage';
import RoomAppealsPage from '../features/reports/RoomAppealsPage';
import PendingReviewRoomsPage from '../features/reports/PendingReviewRoomsPage';
import CommentReportsPage from '../features/reports/CommentReportsPage';
import ContractsPage from '../features/contracts/ContractsPage';
import AuditLogPage from '../features/auditlog/AuditLogPage';
import OwnerVerificationsPage from '../features/verifications/OwnerVerificationsPage';

export default function AppRouter() {
  return (
    <BrowserRouter>
      <Routes>
        <Route path="/login" element={<LoginPage />} />
        <Route element={<ProtectedRoute />}>
          <Route element={<AdminLayout />}>
            <Route path="/" element={<DashboardPage />} />
            <Route path="/users" element={<UsersPage />} />
            <Route path="/rooms" element={<RoomsPage />} />
            <Route path="/reports/rooms" element={<RoomReportsPage />} />
            <Route path="/reports/appeals" element={<RoomAppealsPage />} />
            <Route path="/reports/pending-review" element={<PendingReviewRoomsPage />} />
            <Route path="/reports/comments" element={<CommentReportsPage />} />
            <Route path="/contracts" element={<ContractsPage />} />
            <Route path="/audit-logs" element={<AuditLogPage />} />
            <Route path="/owner-verifications" element={<OwnerVerificationsPage />} />
          </Route>
        </Route>
        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </BrowserRouter>
  );
}
