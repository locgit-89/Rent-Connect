import { useEffect, useState } from 'react';
import { Modal, Descriptions, Image, Space, Button, Input, Tag, message, Popconfirm } from 'antd';
import { roomsApi } from '../rooms/roomsApi';
import { resolveImageUrl } from '../../core/apiClient';
import { formatVnd } from '../../core/format';

/**
 * yêu cầu 3 (2026-07-15) - popup "Xem thông tin" dùng chung cho trang Báo
 * cáo phòng (report chưa xử lý, phòng còn AVAILABLE/RENTED bình thường) và
 * trang Xét duyệt phòng (phòng đang PENDING_ADMIN_REVIEW, chủ nhà đã sửa
 * sau khi bị ẩn). 4 nút: Gửi thông báo / Ẩn phòng / Chấp nhận / Xóa phòng.
 * showEditedFlags=true chỉ ở trang Xét duyệt phòng (yêu cầu 3, "đã sửa ảnh"/
 * "đã sửa mô tả").
 */
export default function RoomInfoModal({ roomId, open, onClose, onDone, showEditedFlags }) {
  const [room, setRoom] = useState(null);
  const [loading, setLoading] = useState(false);
  const [notifying, setNotifying] = useState(false);
  const [content, setContent] = useState('');

  useEffect(() => {
    if (!open || !roomId) return;
    setLoading(true);
    setContent('');
    setNotifying(false);
    roomsApi
      .detail(roomId)
      .then(setRoom)
      .catch((err) => message.error(err.message))
      .finally(() => setLoading(false));
  }, [open, roomId]);

  const act = async (fn, successMsg) => {
    try {
      await fn();
      message.success(successMsg);
      onDone?.();
      onClose();
    } catch (err) {
      message.error(err.message);
    }
  };

  const sendNotify = () => {
    if (!content.trim()) {
      message.warning('Please enter the notification content');
      return;
    }
    act(() => roomsApi.notify(roomId, content.trim()), 'Notification sent to the owner');
  };

  return (
    <Modal title="Room information" open={open} onCancel={onClose} footer={null} width={640} destroyOnHidden>
      {loading || !room ? (
        'Loading...'
      ) : (
        <>
          {room.images?.length > 0 && (
            <Image.PreviewGroup>
              <Space wrap style={{ marginBottom: 12 }}>
                {room.images.map((url) => (
                  <Image key={url} src={resolveImageUrl(url)} width={100} height={80} style={{ objectFit: 'cover' }} />
                ))}
              </Space>
            </Image.PreviewGroup>
          )}
          <Descriptions column={1} size="small" bordered>
            <Descriptions.Item label="Room name">{room.title}</Descriptions.Item>
            <Descriptions.Item label="Owner">
              {room.ownerName} — {room.ownerPhone}
            </Descriptions.Item>
            <Descriptions.Item label="Address">{room.address}</Descriptions.Item>
            <Descriptions.Item label="Description">{room.description || '-'}</Descriptions.Item>
            <Descriptions.Item label="Price">{formatVnd(room.price)}</Descriptions.Item>
            <Descriptions.Item label="Status">{room.status}</Descriptions.Item>
            <Descriptions.Item label="Report count">{room.reportCount ?? '-'}</Descriptions.Item>
            {showEditedFlags && (
              <Descriptions.Item label="Owner has updated">
                <Space>
                  <Tag color={room.photosEdited ? 'blue' : 'default'}>
                    {room.photosEdited ? 'Photos updated' : 'Photos not updated'}
                  </Tag>
                  <Tag color={room.descriptionEdited ? 'blue' : 'default'}>
                    {room.descriptionEdited ? 'Description updated' : 'Description not updated'}
                  </Tag>
                </Space>
              </Descriptions.Item>
            )}
          </Descriptions>

          <div style={{ marginTop: 16 }}>
            {notifying ? (
              <Space.Compact style={{ width: '100%' }}>
                <Input
                  placeholder="Enter the notification content for the owner..."
                  value={content}
                  onChange={(e) => setContent(e.target.value)}
                  onPressEnter={sendNotify}
                />
                <Button type="primary" onClick={sendNotify}>
                  Send
                </Button>
              </Space.Compact>
            ) : (
              <Space wrap>
                <Button onClick={() => setNotifying(true)}>Notify owner</Button>
                <Popconfirm
                  title="Hide this room from the map?"
                  description="The owner will need to fix it and resubmit for admin review."
                  onConfirm={() => act(() => roomsApi.hide(roomId), 'Room hidden')}
                >
                  <Button>Hide room</Button>
                </Popconfirm>
                <Popconfirm
                  title="Approve this room?"
                  description="The room will reappear on the map and be removed from this page."
                  onConfirm={() => act(() => roomsApi.approve(roomId), 'Approved')}
                >
                  <Button type="primary">Approve</Button>
                </Popconfirm>
                <Popconfirm
                  title="Permanently delete this room?"
                  description="The owner will receive a system warning message. This cannot be undone."
                  onConfirm={() => act(() => roomsApi.remove(roomId), 'Room deleted')}
                >
                  <Button danger>Delete room</Button>
                </Popconfirm>
              </Space>
            )}
          </div>
        </>
      )}
    </Modal>
  );
}
