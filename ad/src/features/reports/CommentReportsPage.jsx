import { useEffect, useState, useCallback } from 'react';
import { Table, Button, Space, Popconfirm, message } from 'antd';
import { commentReportsApi } from './commentReportsApi';
import { formatDateTime } from '../../core/format';

export default function CommentReportsPage() {
  const [reports, setReports] = useState([]);
  const [loading, setLoading] = useState(false);

  const load = useCallback(() => {
    setLoading(true);
    commentReportsApi
      .list()
      .then(setReports)
      .catch((err) => message.error(err.message))
      .finally(() => setLoading(false));
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const resolve = async (id, approve) => {
    try {
      await commentReportsApi.resolve(id, approve);
      message.success(approve ? 'Approved, comment has been hidden' : 'Report rejected');
      load();
    } catch (err) {
      message.error(err.message);
    }
  };

  const columns = [
    { title: 'Comment content', dataIndex: 'commentContent' },
    { title: 'Reporter', dataIndex: 'reporterName' },
    { title: 'Reason', dataIndex: 'reason' },
    { title: 'Time', dataIndex: 'createdAt', render: formatDateTime },
    {
      title: 'Action',
      render: (_, r) => (
        <Space>
          <Popconfirm
            title="Approve report? The comment will be hidden."
            onConfirm={() => resolve(r.id, true)}
          >
            <Button size="small" type="primary" danger>
              Approve (hide comment)
            </Button>
          </Popconfirm>
          <Popconfirm title="Reject this report?" onConfirm={() => resolve(r.id, false)}>
            <Button size="small">Reject</Button>
          </Popconfirm>
        </Space>
      ),
    },
  ];

  return (
    <Table
      rowKey="id"
      columns={columns}
      dataSource={reports}
      loading={loading}
      locale={{ emptyText: 'No reports pending review' }}
    />
  );
}
