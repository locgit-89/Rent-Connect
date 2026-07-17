import { useEffect, useState, useCallback } from 'react';
import { Table, Button, message } from 'antd';
import { roomReportsApi } from './roomReportsApi';
import RoomInfoModal from './RoomInfoModal';
import { formatDateTime } from '../../core/format';

/**
 * A5 - danh sách báo cáo vi phạm phòng đang chờ xử lý. yêu cầu 3 (2026-07-15):
 * nút "Xem thông tin" mở popup chi tiết phòng với 4 hành động (gửi thông báo/
 * ẩn/chấp nhận/xóa), thay cho cặp Duyệt/Từ chối cũ (đã gộp vào popup này).
 */
export default function RoomReportsPage() {
  const [reports, setReports] = useState([]);
  const [loading, setLoading] = useState(false);
  const [openRoomId, setOpenRoomId] = useState(null);

  const load = useCallback(() => {
    setLoading(true);
    roomReportsApi
      .list()
      .then(setReports)
      .catch((err) => message.error(err.message))
      .finally(() => setLoading(false));
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const columns = [
    { title: 'Room', dataIndex: 'roomTitle' },
    { title: 'Reporter', dataIndex: 'reporterName' },
    { title: 'Reason', dataIndex: 'reason' },
    { title: 'Time', dataIndex: 'createdAt', render: formatDateTime },
    {
      title: 'Action',
      render: (_, r) => (
        <Button size="small" onClick={() => setOpenRoomId(r.roomId)}>
          View info
        </Button>
      ),
    },
  ];

  return (
    <div>
      <Table
        rowKey="id"
        columns={columns}
        dataSource={reports}
        loading={loading}
        locale={{ emptyText: 'No reports pending review' }}
      />
      <RoomInfoModal
        roomId={openRoomId}
        open={!!openRoomId}
        onClose={() => setOpenRoomId(null)}
        onDone={load}
      />
    </div>
  );
}
