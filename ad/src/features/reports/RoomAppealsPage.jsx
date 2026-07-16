import { useEffect, useState, useCallback } from 'react';
import { Table, Button, Modal, Image, message } from 'antd';
import { roomAppealsApi } from './roomAppealsApi';
import { resolveImageUrl } from '../../core/apiClient';
import { formatDateTime } from '../../core/format';

/**
 * 2026-07-16 - "Khiếu nại chủ nhà": chủ nhà phản hồi lại 1 thông báo của
 * admin về phòng của họ (nút "Thông báo từ admin" trên thẻ phòng -> popup ->
 * "Khiếu nại"). Kênh 1 chiều, chỉ đọc - không có nút duyệt/từ chối.
 */
export default function RoomAppealsPage() {
  const [appeals, setAppeals] = useState([]);
  const [loading, setLoading] = useState(false);
  const [detail, setDetail] = useState(null);

  const load = useCallback(() => {
    setLoading(true);
    roomAppealsApi
      .list()
      .then(setAppeals)
      .catch((err) => message.error(err.message))
      .finally(() => setLoading(false));
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const columns = [
    { title: 'Room', dataIndex: 'roomTitle' },
    { title: 'Owner', dataIndex: 'ownerName' },
    { title: 'Phone number', dataIndex: 'ownerPhone' },
    { title: 'Content', dataIndex: 'content', ellipsis: true },
    { title: 'Sent at', dataIndex: 'createdAt', render: formatDateTime },
    {
      title: 'Action',
      render: (_, r) => (
        <Button size="small" onClick={() => setDetail(r)}>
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
        dataSource={appeals}
        loading={loading}
        locale={{ emptyText: 'No appeals yet' }}
      />

      <Modal
        title={`Appeal - ${detail?.roomTitle ?? ''}`}
        open={!!detail}
        onCancel={() => setDetail(null)}
        footer={null}
        destroyOnHidden
      >
        {detail && (
          <>
            <p>
              <b>Owner:</b> {detail.ownerName} — {detail.ownerPhone}
            </p>
            <p>
              <b>Sent at:</b> {formatDateTime(detail.createdAt)}
            </p>
            <p style={{ whiteSpace: 'pre-wrap' }}>{detail.content}</p>
            {detail.imageUrl && (
              <Image src={resolveImageUrl(detail.imageUrl)} width={280} alt="Attached evidence" />
            )}
          </>
        )}
      </Modal>
    </div>
  );
}
