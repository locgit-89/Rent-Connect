import { useEffect, useState, useCallback } from 'react';
import { Table, Button, message } from 'antd';
import { roomsApi } from '../rooms/roomsApi';
import RoomInfoModal from './RoomInfoModal';

/**
 * yêu cầu 3 (2026-07-15) - "Xét duyệt phòng": nằm cùng cấp với Báo cáo phòng,
 * liệt kê các phòng chủ nhà đã sửa lại sau khi bị admin ẩn (PENDING_ADMIN_REVIEW),
 * dùng chung popup RoomInfoModal (hiện thêm "đã sửa ảnh"/"đã sửa mô tả").
 */
export default function PendingReviewRoomsPage() {
  const [rooms, setRooms] = useState([]);
  const [loading, setLoading] = useState(false);
  const [openRoomId, setOpenRoomId] = useState(null);

  const load = useCallback(() => {
    setLoading(true);
    roomsApi
      .pendingReview()
      .then(setRooms)
      .catch((err) => message.error(err.message))
      .finally(() => setLoading(false));
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const columns = [
    { title: 'Room', dataIndex: 'title' },
    { title: 'Address', dataIndex: 'address' },
    { title: 'Owner', dataIndex: 'ownerName' },
    { title: 'Phone number', dataIndex: 'ownerPhone' },
    {
      title: 'Action',
      render: (_, r) => (
        <Button size="small" onClick={() => setOpenRoomId(r.id)}>
          View details
        </Button>
      ),
    },
  ];

  return (
    <div>
      <Table
        rowKey="id"
        columns={columns}
        dataSource={rooms}
        loading={loading}
        locale={{ emptyText: 'No rooms pending admin review' }}
      />
      <RoomInfoModal
        roomId={openRoomId}
        open={!!openRoomId}
        onClose={() => setOpenRoomId(null)}
        onDone={load}
        showEditedFlags
      />
    </div>
  );
}
