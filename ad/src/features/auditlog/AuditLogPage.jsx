import { useEffect, useState } from 'react';
import { Table, Tag, message } from 'antd';
import { auditLogApi } from './auditLogApi';
import { formatDateTime } from '../../core/format';

export default function AuditLogPage() {
  const [logs, setLogs] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    auditLogApi
      .list()
      .then(setLogs)
      .catch((err) => message.error(err.message))
      .finally(() => setLoading(false));
  }, []);

  const columns = [
    { title: 'Time', dataIndex: 'createdAt', render: formatDateTime },
    { title: 'Admin', dataIndex: 'adminName' },
    { title: 'Action', dataIndex: 'action', render: (a) => <Tag>{a}</Tag> },
    { title: 'Target', dataIndex: 'targetType' },
    { title: 'Target ID', dataIndex: 'targetId' },
    { title: 'Detail', dataIndex: 'detail' },
  ];

  return (
    <Table
      rowKey="id"
      columns={columns}
      dataSource={logs}
      loading={loading}
      locale={{ emptyText: 'No activity recorded yet' }}
    />
  );
}
