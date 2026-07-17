import { useEffect, useState, useCallback } from 'react';
import {
  Table,
  Input,
  Button,
  Space,
  Tag,
  Drawer,
  Modal,
  Form,
  message,
  Popconfirm,
  Row,
  Col,
  List,
  Descriptions,
  Image,
} from 'antd';
import { usersApi } from './usersApi';
import { useAuth } from '../../context/AuthContext';
import { resolveImageUrl } from '../../core/apiClient';
import { formatVnd, formatDateTime } from '../../core/format';

const VERIFICATION_STATUS_COLOR = { PENDING: 'gold', VERIFIED: 'green', REJECTED: 'red' };

/**
 * yêu cầu 3 (2026-07-15) - hồ sơ xác thực chủ nhà (mock eKYC), hiển thị phía
 * trên mục "Owner role" trong popup chi tiết user, chỉ khi user đó đã từng nộp.
 */
function OwnerVerificationSection({ v }) {
  if (!v) return null;
  return (
    <div style={{ marginBottom: 24 }}>
      <h4>
        Owner identity verification{' '}
        <Tag color={VERIFICATION_STATUS_COLOR[v.status]}>{v.status}</Tag>
      </h4>
      <Image.PreviewGroup>
        <Space wrap style={{ marginBottom: 12 }}>
          <Image src={resolveImageUrl(v.idFrontUrl)} width={100} height={80} style={{ objectFit: 'cover' }} alt="ID front" />
          <Image src={resolveImageUrl(v.idBackUrl)} width={100} height={80} style={{ objectFit: 'cover' }} alt="ID back" />
        </Space>
      </Image.PreviewGroup>
      <Descriptions column={1} size="small" bordered>
        <Descriptions.Item label="Full name (submitted)">{v.fullName}</Descriptions.Item>
        <Descriptions.Item label="ID card number (submitted)">{v.citizenId}</Descriptions.Item>
        <Descriptions.Item label="Address (submitted)">{v.citizenAddress}</Descriptions.Item>
        <Descriptions.Item label="Bank account number">{v.bankAccountNumber}</Descriptions.Item>
        <Descriptions.Item label="OCR result">
          {v.documentValid === false ? <Tag color="red">Document invalid</Tag> : <Tag color="green">Document valid</Tag>}
          {' '}name: {v.ocrName || '-'}, ID: {v.ocrCitizenId || '-'}
        </Descriptions.Item>
        <Descriptions.Item label="Bank match">{v.bankMatched ? 'Matched' : 'Not matched'}</Descriptions.Item>
        {v.status === 'REJECTED' && (
          <Descriptions.Item label="Reject reason">{v.rejectReason}</Descriptions.Item>
        )}
        <Descriptions.Item label="Reviewed at">{v.reviewedAt ? formatDateTime(v.reviewedAt) : '-'}</Descriptions.Item>
      </Descriptions>
    </div>
  );
}

const { TextArea } = Input;

/** yêu cầu 4 (2026-07-15) - 1 dòng số liệu dạng nút bấm: số liệu nằm ngoài nút, bấm nút mới mở danh sách. */
function StatRow({ label, count, onView }) {
  return (
    <div
      style={{
        display: 'flex',
        justifyContent: 'space-between',
        alignItems: 'center',
        padding: '6px 0',
        borderBottom: '1px solid #f0f0f0',
      }}
    >
      <span>
        {label}: <b>{count}</b>
      </span>
      <Button size="small" onClick={onView}>
        View
      </Button>
    </div>
  );
}

export default function UsersPage() {
  const { user: currentAdmin } = useAuth();
  const [query, setQuery] = useState('');
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(false);
  const [detailUser, setDetailUser] = useState(null);
  const [warnTarget, setWarnTarget] = useState(null);
  const [warnForm] = Form.useForm();
  const [drillDown, setDrillDown] = useState(null); // { title, items, render }

  const load = useCallback((q) => {
    setLoading(true);
    usersApi
      .search(q)
      .then(setUsers)
      .catch((err) => message.error(err.message))
      .finally(() => setLoading(false));
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const openDetail = async (id) => {
    try {
      setDetailUser(await usersApi.detail(id));
    } catch (err) {
      message.error(err.message);
    }
  };

  const toggleLock = async (u) => {
    try {
      if (u.locked) await usersApi.unlock(u.id);
      else await usersApi.lock(u.id);
      message.success(u.locked ? 'Account unlocked' : 'Account locked');
      load(query);
    } catch (err) {
      message.error(err.message);
    }
  };

  const removeUser = async (id) => {
    try {
      await usersApi.remove(id);
      message.success('Account deleted');
      load(query);
    } catch (err) {
      message.error(err.message);
    }
  };

  const sendWarning = async () => {
    try {
      const values = await warnForm.validateFields();
      await usersApi.warn(warnTarget.id, values.content);
      message.success('Warning sent');
      setWarnTarget(null);
      warnForm.resetFields();
    } catch (err) {
      if (err?.errorFields) return;
      message.error(err.message);
    }
  };

  const columns = [
    { title: 'ID', dataIndex: 'id', width: 70 },
    { title: 'Name', dataIndex: 'name' },
    { title: 'Phone number', dataIndex: 'phone' },
    {
      title: 'Role',
      dataIndex: 'admin',
      render: (admin) =>
        admin ? <Tag color="blue">Admin</Tag> : <Tag>User</Tag>,
    },
    {
      title: 'Status',
      dataIndex: 'locked',
      render: (locked) =>
        locked ? <Tag color="red">Locked</Tag> : <Tag color="green">Active</Tag>,
    },
    {
      title: 'Action',
      render: (_, u) => {
        const isSelf = currentAdmin?.id === u.id;
        return (
          <Space>
            <Button size="small" onClick={() => openDetail(u.id)}>
              Details
            </Button>
            <Button size="small" onClick={() => setWarnTarget(u)}>
              Warn
            </Button>
            <Button size="small" disabled={isSelf} onClick={() => toggleLock(u)}>
              {u.locked ? 'Unlock' : 'Lock'}
            </Button>
            <Popconfirm
              title="Delete this account?"
              description="This will delete all related rooms, contracts and messages. This cannot be undone."
              onConfirm={() => removeUser(u.id)}
              disabled={isSelf}
            >
              <Button size="small" danger disabled={isSelf}>
                Delete
              </Button>
            </Popconfirm>
          </Space>
        );
      },
    },
  ];

  return (
    <div>
      <Space style={{ marginBottom: 16 }}>
        <Input.Search
          placeholder="Search by name or phone number"
          allowClear
          onSearch={(value) => {
            setQuery(value);
            load(value);
          }}
          style={{ width: 320 }}
        />
      </Space>
      <Table rowKey="id" columns={columns} dataSource={users} loading={loading} />

      {/* yêu cầu 4 (2026-07-15) - 2 cột: chủ nhà (trái) / khách thuê (phải), moi
          thong tin la 1 dong dang nut, so lieu nam ngoai nut, bam "Xem" moi mo
          danh sach lien quan dang popup. */}
      <Drawer
        title={detailUser?.name}
        open={!!detailUser}
        onClose={() => setDetailUser(null)}
        width={640}
      >
        {detailUser && (
          <>
            <p>Phone number: {detailUser.phone}</p>
            <p>Created: {formatDateTime(detailUser.createdAt)}</p>
            <p>Status: {detailUser.locked ? 'Locked' : 'Active'}</p>

            <OwnerVerificationSection v={detailUser.ownerVerification} />

            <Row gutter={24}>
              <Col span={12}>
                <h4>Owner role</h4>
                <StatRow
                  label="Addresses with rooms"
                  count={new Set(detailUser.ownedRooms.map((r) => r.addressId)).size}
                  onView={() =>
                    setDrillDown({
                      title: 'Addresses with rooms',
                      items: [...new Set(detailUser.ownedRooms.map((r) => r.address))],
                      render: (a) => a,
                    })
                  }
                />
                <StatRow
                  label="Rooms owned"
                  count={detailUser.ownedRooms.length}
                  onView={() =>
                    setDrillDown({
                      title: 'Rooms owned',
                      items: detailUser.ownedRooms,
                      render: (r) => `${r.title} — ${r.priceLabel} — ${r.status}`,
                    })
                  }
                />
                <StatRow
                  label="Vacant rooms"
                  count={detailUser.ownedRooms.filter((r) => r.status === 'AVAILABLE').length}
                  onView={() =>
                    setDrillDown({
                      title: 'Vacant rooms',
                      items: detailUser.ownedRooms.filter((r) => r.status === 'AVAILABLE'),
                      render: (r) => `${r.title} — ${r.priceLabel}`,
                    })
                  }
                />
                <StatRow
                  label="Rooms currently rented"
                  count={detailUser.ownedRooms.filter((r) => r.status === 'RENTED').length}
                  onView={() =>
                    setDrillDown({
                      title: 'Rooms currently rented',
                      items: detailUser.ownedRooms.filter((r) => r.status === 'RENTED'),
                      render: (r) => `${r.title} — ${r.priceLabel}`,
                    })
                  }
                />
                <h4 style={{ marginTop: 16 }}>Contracts (owner role)</h4>
                <List
                  size="small"
                  bordered
                  dataSource={detailUser.contractsAsOwner}
                  locale={{ emptyText: 'No contracts' }}
                  renderItem={(c) => (
                    <List.Item>
                      {c.roomTitle} — {c.tenantName} — {c.status}
                    </List.Item>
                  )}
                />
              </Col>
              <Col span={12}>
                <h4>Tenant role</h4>
                <StatRow
                  label="Rooms rented (total)"
                  count={detailUser.contractsAsTenant.length}
                  onView={() =>
                    setDrillDown({
                      title: 'Rooms rented (total)',
                      items: detailUser.contractsAsTenant,
                      render: (c) => `${c.roomTitle} — ${formatVnd(c.price)} — ${c.status}`,
                    })
                  }
                />
                <StatRow
                  label="Rooms currently renting"
                  count={detailUser.contractsAsTenant.filter((c) => c.status === 'ACTIVE').length}
                  onView={() =>
                    setDrillDown({
                      title: 'Rooms currently renting',
                      items: detailUser.contractsAsTenant.filter((c) => c.status === 'ACTIVE'),
                      render: (c) => `${c.roomTitle} — ${formatVnd(c.price)}`,
                    })
                  }
                />
              </Col>
            </Row>
          </>
        )}
      </Drawer>

      <Modal
        title={drillDown?.title}
        open={!!drillDown}
        onCancel={() => setDrillDown(null)}
        footer={null}
        destroyOnHidden
      >
        <List
          size="small"
          bordered
          dataSource={drillDown?.items ?? []}
          locale={{ emptyText: 'No data' }}
          renderItem={(item) => <List.Item>{drillDown.render(item)}</List.Item>}
        />
      </Modal>

      <Modal
        title={`Send warning to ${warnTarget?.name ?? ''}`}
        open={!!warnTarget}
        onCancel={() => setWarnTarget(null)}
        onOk={sendWarning}
        okText="Send"
        cancelText="Cancel"
        destroyOnHidden
      >
        <Form form={warnForm} layout="vertical">
          <Form.Item
            name="content"
            label="Warning content"
            rules={[{ required: true, message: 'Please enter the content' }]}
          >
            <TextArea rows={4} />
          </Form.Item>
        </Form>
      </Modal>
    </div>
  );
}
