import { useEffect, useState } from 'react';
import { Row, Col, Card, Statistic, Spin, Alert } from 'antd';
import {
  PieChart,
  Pie,
  Cell,
  Tooltip,
  Legend,
  ResponsiveContainer,
} from 'recharts';
import { useNavigate } from 'react-router-dom';
import { statsApi } from './statsApi';
import { formatVnd } from '../../core/format';

const STATUS_COLORS = {
  AVAILABLE: '#52c41a',
  PENDING_CONFIRMATION: '#faad14',
  RENTED: '#1677ff',
};
const STATUS_LABELS = {
  AVAILABLE: 'Vacant',
  PENDING_CONFIRMATION: 'Pending confirmation',
  RENTED: 'Rented',
};

export default function DashboardPage() {
  const navigate = useNavigate();
  const [stats, setStats] = useState(null);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    statsApi
      .get()
      .then(setStats)
      .catch((err) => setError(err.message))
      .finally(() => setLoading(false));
  }, []);

  if (loading) return <Spin size="large" style={{ marginTop: 64 }} />;
  if (error) return <Alert type="error" message={error} showIcon />;

  const roomChartData = [
    { key: 'AVAILABLE', value: stats.roomsAvailable },
    { key: 'PENDING_CONFIRMATION', value: stats.roomsPendingConfirmation },
    { key: 'RENTED', value: stats.roomsRented },
  ].filter((d) => d.value > 0);

  const totalRooms =
    stats.roomsAvailable + stats.roomsPendingConfirmation + stats.roomsRented;

  return (
    <div>
      <Row gutter={[16, 16]}>
        <Col xs={24} sm={12} md={6}>
          <Card>
            <Statistic title="Total users" value={stats.totalUsers} />
            <div style={{ color: '#888', marginTop: 8 }}>
              {stats.totalOwners} owners · {stats.totalTenants} tenants
            </div>
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card>
            <Statistic title="Total rooms" value={totalRooms} />
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card>
            <Statistic
              title="Active contracts"
              value={stats.activeContracts}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card>
            <Statistic
              title="Reports pending review"
              value={stats.pendingReportsTotal}
              valueStyle={
                stats.pendingReportsTotal > 0 ? { color: '#cf1322' } : undefined
              }
            />
            <div style={{ color: '#888', marginTop: 8 }}>
              {stats.pendingRoomReports} rooms · {stats.pendingCommentReports}{' '}
              comments
            </div>
          </Card>
        </Col>
      </Row>

      <Row gutter={[16, 16]} style={{ marginTop: 16 }}>
        <Col xs={24} md={12}>
          <Card title="Estimated revenue (total price of rented rooms)">
            <Statistic value={formatVnd(stats.estimatedRevenue)} />
          </Card>
        </Col>
        <Col xs={24} md={12}>
          <Card title="Rooms by status">
            <ResponsiveContainer width="100%" height={220}>
              <PieChart>
                <Pie
                  data={roomChartData}
                  dataKey="value"
                  nameKey="key"
                  outerRadius={80}
                  label={(entry) => STATUS_LABELS[entry.key]}
                >
                  {roomChartData.map((entry) => (
                    <Cell key={entry.key} fill={STATUS_COLORS[entry.key]} />
                  ))}
                </Pie>
                <Tooltip
                  formatter={(value, name) => [value, STATUS_LABELS[name]]}
                />
                <Legend formatter={(value) => STATUS_LABELS[value]} />
              </PieChart>
            </ResponsiveContainer>
          </Card>
        </Col>
      </Row>

      {/* yêu cầu 1/2/3 (2026-07-15) - số liệu quản lý xác thực chủ nhà + kiểm
          duyệt phòng, bấm vào thẻ để đi thẳng tới trang xử lý tương ứng. */}
      <h3 style={{ marginTop: 24 }}>Owner verification &amp; room review</h3>
      <Row gutter={[16, 16]}>
        <Col xs={24} sm={12} md={6}>
          <Card hoverable onClick={() => navigate('/owner-verifications')}>
            <Statistic
              title="Owners pending review"
              value={stats.ownerVerificationsPending}
              valueStyle={stats.ownerVerificationsPending > 0 ? { color: '#faad14' } : undefined}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card hoverable onClick={() => navigate('/owner-verifications')}>
            <Statistic title="Owners verified" value={stats.ownerVerificationsVerified} />
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card hoverable onClick={() => navigate('/owner-verifications')}>
            <Statistic
              title="Owners rejected"
              value={stats.ownerVerificationsRejected}
              valueStyle={stats.ownerVerificationsRejected > 0 ? { color: '#cf1322' } : undefined}
            />
          </Card>
        </Col>
        <Col xs={24} sm={12} md={6}>
          <Card hoverable onClick={() => navigate('/reports/pending-review')}>
            <Statistic
              title="Rooms pending AI/admin review"
              value={stats.roomsPendingAiReview + stats.roomsPendingAdminReview}
              valueStyle={
                stats.roomsPendingAiReview + stats.roomsPendingAdminReview > 0
                  ? { color: '#faad14' }
                  : undefined
              }
            />
          </Card>
        </Col>
      </Row>
    </div>
  );
}
