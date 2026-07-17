import { useEffect, useState, useCallback } from 'react';
import { Table, Select, Input, Space, Tag, message } from 'antd';
import { contractsApi } from './contractsApi';
import { formatVnd, formatDate } from '../../core/format';

const STATUS_OPTIONS = [
  { value: 'ACTIVE', label: 'Active' },
  { value: 'ENDED', label: 'Ended' },
];

export default function ContractsPage() {
  const [contracts, setContracts] = useState([]);
  const [loading, setLoading] = useState(false);
  const [status, setStatus] = useState(undefined);
  const [query, setQuery] = useState('');

  const load = useCallback(
    (params) => {
      setLoading(true);
      contractsApi
        .search(params ?? { status, query: query || undefined })
        .then(setContracts)
        .catch((err) => message.error(err.message))
        .finally(() => setLoading(false));
    },
    [status, query],
  );

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const columns = [
    { title: 'Room', dataIndex: 'roomTitle' },
    { title: 'Owner', dataIndex: 'ownerName' },
    { title: 'Tenant', dataIndex: 'tenantName' },
    { title: 'Price', dataIndex: 'price', render: formatVnd },
    {
      title: 'Deposit',
      dataIndex: 'deposit',
      render: (v) => (v != null ? formatVnd(v) : '-'),
    },
    {
      title: 'Status',
      dataIndex: 'status',
      render: (s) => (
        <Tag color={s === 'ACTIVE' ? 'green' : 'default'}>
          {STATUS_OPTIONS.find((o) => o.value === s)?.label ?? s}
        </Tag>
      ),
    },
    { title: 'Started', dataIndex: 'startedAt', render: formatDate },
    { title: 'Ended', dataIndex: 'endedAt', render: formatDate },
  ];

  return (
    <div>
      <Space style={{ marginBottom: 16 }}>
        <Select
          allowClear
          placeholder="Status"
          style={{ width: 180 }}
          options={STATUS_OPTIONS}
          value={status}
          onChange={(v) => {
            setStatus(v);
            load({ status: v, query: query || undefined });
          }}
        />
        <Input.Search
          placeholder="Search by room/tenant/owner name"
          allowClear
          style={{ width: 320 }}
          onSearch={(v) => {
            setQuery(v);
            load({ status, query: v || undefined });
          }}
        />
      </Space>
      <Table rowKey="id" columns={columns} dataSource={contracts} loading={loading} />
    </div>
  );
}
