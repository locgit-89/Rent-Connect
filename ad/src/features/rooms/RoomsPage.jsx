import { useEffect, useState, useCallback, useMemo } from 'react';
import {
  Table,
  Input,
  Select,
  Space,
  Tag,
  Button,
  Popconfirm,
  Modal,
  Segmented,
  message,
} from 'antd';
import { roomsApi } from './roomsApi';
import RoomInfoModal from '../reports/RoomInfoModal';

const STATUS_OPTIONS = [
  { value: 'AVAILABLE', label: 'Vacant' },
  { value: 'PENDING_CONFIRMATION', label: 'Pending confirmation' },
  { value: 'RENTED', label: 'Rented' },
  { value: 'PENDING_REVIEW', label: 'Pending AI review' },
  { value: 'HIDDEN_BY_ADMIN', label: 'Hidden by admin' },
  { value: 'PENDING_ADMIN_REVIEW', label: 'Pending admin review' },
  { value: 'DISABLED', label: 'Disabled' },
];
const STATUS_COLOR = {
  AVAILABLE: 'green',
  PENDING_CONFIRMATION: 'gold',
  RENTED: 'blue',
  PENDING_REVIEW: 'gold',
  HIDDEN_BY_ADMIN: 'red',
  PENDING_ADMIN_REVIEW: 'gold',
  DISABLED: 'default',
};

/**
 * A4 - quản lý toàn bộ phòng. yêu cầu 6 (2026-07-15): admin KHÔNG còn sửa
 * được thông tin phòng trực tiếp, chỉ gửi thông báo cho chủ nhà tự sửa +
 * hiển thị số lần bị báo cáo. yêu cầu 5: 3 chế độ xem Tất cả/Theo địa chỉ/
 * Theo chủ nhà.
 */
export default function RoomsPage() {
  const [rooms, setRooms] = useState([]);
  const [loading, setLoading] = useState(false);
  const [status, setStatus] = useState(undefined);
  const [query, setQuery] = useState('');
  const [view, setView] = useState('all');
  const [notifyRoom, setNotifyRoom] = useState(null);
  const [notifyContent, setNotifyContent] = useState('');
  const [infoRoomId, setInfoRoomId] = useState(null);
  const [addressDetail, setAddressDetail] = useState(null); // { label, rooms }

  const load = useCallback(
    (params) => {
      setLoading(true);
      roomsApi
        .search(params ?? { status, query: query || undefined })
        .then(setRooms)
        .catch((err) => message.error(err.message))
        .finally(() => setLoading(false));
    },
    [status, query],
  );

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const removeRoom = async (id) => {
    try {
      await roomsApi.remove(id);
      message.success('Room deleted');
      load();
    } catch (err) {
      message.error(err.message);
    }
  };

  const sendDisableNotice = async () => {
    if (!notifyContent.trim()) {
      message.warning('Please enter the notification content');
      return;
    }
    try {
      await roomsApi.disable(notifyRoom.id, notifyContent.trim());
      message.success('Notification sent and room disabled');
      setNotifyRoom(null);
      setNotifyContent('');
      load();
    } catch (err) {
      message.error(err.message);
    }
  };

  const columns = [
    { title: 'Room name', dataIndex: 'title' },
    { title: 'Address', dataIndex: 'address' },
    { title: 'Owner', dataIndex: 'ownerName' },
    { title: 'Price', dataIndex: 'priceLabel' },
    {
      title: 'Status',
      dataIndex: 'status',
      render: (s) => (
        <Tag color={STATUS_COLOR[s]}>
          {STATUS_OPTIONS.find((o) => o.value === s)?.label ?? s}
        </Tag>
      ),
    },
    {
      title: 'Report count',
      dataIndex: 'reportCount',
      sorter: (a, b) => (a.reportCount ?? 0) - (b.reportCount ?? 0),
    },
    {
      title: 'Action',
      render: (_, room) => (
        <Space>
          <Button size="small" onClick={() => setInfoRoomId(room.id)}>
            View info
          </Button>
          <Button size="small" onClick={() => setNotifyRoom(room)}>
            Notify owner
          </Button>
          <Popconfirm
            title="Delete this room?"
            description="The owner will receive a system warning message. This cannot be undone."
            onConfirm={() => removeRoom(room.id)}
          >
            <Button size="small" danger>
              Delete
            </Button>
          </Popconfirm>
        </Space>
      ),
    },
  ];

  // yêu cầu 5 - gom nhóm theo dia chi tu danh sach rooms hien co (theo bo loc dang ap dung).
  const byAddress = useMemo(() => {
    const map = new Map();
    for (const r of rooms) {
      if (!map.has(r.addressId)) {
        map.set(r.addressId, {
          addressId: r.addressId,
          label: r.addressLabel,
          address: r.address,
          ownerName: r.ownerName,
          ownerPhone: r.ownerPhone,
          ownerId: r.ownerId,
          rooms: [],
        });
      }
      map.get(r.addressId).rooms.push(r);
    }
    return [...map.values()];
  }, [rooms]);

  const byOwner = useMemo(() => {
    const map = new Map();
    for (const a of byAddress) {
      if (!map.has(a.ownerId)) {
        map.set(a.ownerId, { ownerId: a.ownerId, ownerName: a.ownerName, addresses: [] });
      }
      map.get(a.ownerId).addresses.push(a);
    }
    return [...map.values()].sort((x, y) => x.ownerName.localeCompare(y.ownerName, 'vi'));
  }, [byAddress]);

  const addressColumns = [
    { title: 'Address', render: (_, a) => `${a.label} — ${a.address}` },
    { title: 'Owner', dataIndex: 'ownerName' },
    { title: 'Phone number', dataIndex: 'ownerPhone' },
    { title: 'Room count', render: (_, a) => a.rooms.length },
    {
      title: 'Action',
      render: (_, a) => (
        <Button size="small" onClick={() => setAddressDetail(a)}>
          Details
        </Button>
      ),
    },
  ];

  return (
    <div>
      <Space style={{ marginBottom: 16 }} wrap>
        <Segmented
          value={view}
          onChange={setView}
          options={[
            { label: 'All', value: 'all' },
            { label: 'By address', value: 'address' },
            { label: 'By owner', value: 'owner' },
          ]}
        />
        <Select
          allowClear
          placeholder="Status"
          style={{ width: 200 }}
          options={STATUS_OPTIONS}
          value={status}
          onChange={(v) => {
            setStatus(v);
            load({ status: v, query: query || undefined });
          }}
        />
        <Input.Search
          placeholder="Search by name or address"
          allowClear
          style={{ width: 280 }}
          onSearch={(v) => {
            setQuery(v);
            load({ status, query: v || undefined });
          }}
        />
      </Space>

      {view === 'all' && (
        <Table rowKey="id" columns={columns} dataSource={rooms} loading={loading} />
      )}

      {view === 'address' && (
        <Table
          rowKey="addressId"
          columns={addressColumns}
          dataSource={byAddress}
          loading={loading}
        />
      )}

      {view === 'owner' && (
        <div>
          {byOwner.map((o) => (
            <div key={o.ownerId} style={{ marginBottom: 24 }}>
              <h3>{o.ownerName}</h3>
              <Table
                rowKey="addressId"
                columns={addressColumns}
                dataSource={o.addresses}
                pagination={false}
              />
            </div>
          ))}
        </div>
      )}

      <Modal
        title={`Room list — ${addressDetail?.label ?? ''}`}
        open={!!addressDetail}
        onCancel={() => setAddressDetail(null)}
        footer={null}
        width={700}
        destroyOnHidden
      >
        <Table
          rowKey="id"
          columns={columns}
          dataSource={addressDetail?.rooms ?? []}
          pagination={false}
        />
      </Modal>

      <Modal
        title={`Notify & disable — ${notifyRoom?.title ?? ''}`}
        open={!!notifyRoom}
        onCancel={() => setNotifyRoom(null)}
        onOk={sendDisableNotice}
        okText="Send"
        cancelText="Cancel"
        destroyOnHidden
      >
        <p>
          The message will be sent directly to the owner&apos;s messages. The room will be
          removed from the map immediately (if vacant) or once the current contract ends (if
          rented) - the &quot;Rent out&quot; button will disappear from this room&apos;s card.
        </p>
        <Input.TextArea
          rows={4}
          placeholder="Enter the notification content for the owner..."
          value={notifyContent}
          onChange={(e) => setNotifyContent(e.target.value)}
        />
      </Modal>

      <RoomInfoModal
        roomId={infoRoomId}
        open={!!infoRoomId}
        onClose={() => setInfoRoomId(null)}
        onDone={load}
      />
    </div>
  );
}
