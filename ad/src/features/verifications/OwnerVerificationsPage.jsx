import { useEffect, useState, useCallback } from 'react';
import { Table, Tag, Select, Space, Button, Modal, Descriptions, Image, message, Popconfirm, Card, Typography } from 'antd';
import { verificationsApi } from './verificationsApi';
import { maintenanceApi } from './maintenanceApi';
import { resolveImageUrl } from '../../core/apiClient';
import { formatDateTime } from '../../core/format';

const { Text } = Typography;

const STATUS_OPTIONS = [
  { value: 'PENDING', label: 'Pending review' },
  { value: 'VERIFIED', label: 'Verified' },
  { value: 'REJECTED', label: 'Rejected' },
];
const STATUS_COLOR = { PENDING: 'gold', VERIFIED: 'green', REJECTED: 'red' };

/**
 * yêu cầu 1 (2026-07-15) - "phần quản lý chủ nhà nào được chấp nhận, chờ xét
 * duyệt, đã xét duyệt, thời gian". Chỉ xem (không có nút duyệt tay - hồ sơ
 * được EKYCService/BankVerificationService tự động quyết định VERIFIED/
 * REJECTED ngay khi chủ nhà gửi, xem CLAUDE.md gốc).
 */
export default function OwnerVerificationsPage() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(false);
  const [status, setStatus] = useState(undefined);
  const [detail, setDetail] = useState(null);
  const [cleaning, setCleaning] = useState(false);
  const [redacting, setRedacting] = useState(false);

  const load = useCallback((s) => {
    setLoading(true);
    verificationsApi
      .list(s)
      .then(setItems)
      .catch((err) => message.error(err.message))
      .finally(() => setLoading(false));
  }, []);

  useEffect(() => {
    load(status);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const cleanupUploads = async () => {
    setCleaning(true);
    try {
      const msg = await maintenanceApi.cleanupUploads();
      message.success(msg);
    } catch (err) {
      message.error(err.message);
    } finally {
      setCleaning(false);
    }
  };

  const redactIdPhotos = async () => {
    setRedacting(true);
    try {
      const msg = await maintenanceApi.redactIdPhotos();
      message.success(msg);
    } catch (err) {
      message.error(err.message);
    } finally {
      setRedacting(false);
    }
  };

  const columns = [
    { title: 'Full name', dataIndex: 'fullName' },
    { title: 'Account', dataIndex: 'userName' },
    { title: 'Phone number', dataIndex: 'userPhone' },
    {
      title: 'Status',
      dataIndex: 'status',
      render: (s) => (
        <Tag color={STATUS_COLOR[s]}>{STATUS_OPTIONS.find((o) => o.value === s)?.label ?? s}</Tag>
      ),
    },
    { title: 'Submitted', dataIndex: 'createdAt', render: formatDateTime },
    { title: 'Reviewed', dataIndex: 'reviewedAt', render: formatDateTime },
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
      <Space style={{ marginBottom: 16 }}>
        <Select
          allowClear
          placeholder="Status"
          style={{ width: 220 }}
          options={STATUS_OPTIONS}
          value={status}
          onChange={(v) => {
            setStatus(v);
            load(v);
          }}
        />
      </Space>
      <Table rowKey="id" columns={columns} dataSource={items} loading={loading} />

      <Card title="Maintenance" size="small" style={{ marginTop: 24, maxWidth: 640 }}>
        <Space direction="vertical" style={{ width: '100%' }}>
          <div>
            <Text type="secondary">
              Delete every file under uploads/ that is no longer referenced by any user, room, owner
              verification, or utility bill (e.g. leftover files from deleted accounts or ID-card scan
              previews). This also runs automatically every day at 3am.
            </Text>
            <br />
            <Popconfirm
              title="Clean up unused upload files?"
              description="This permanently deletes every orphaned file on disk. It does not change any database data."
              onConfirm={cleanupUploads}
            >
              <Button loading={cleaning} style={{ marginTop: 8 }}>
                Clean up unused upload files
              </Button>
            </Popconfirm>
          </div>
          <div style={{ marginTop: 16 }}>
            <Text type="secondary">
              Replace every submitted ID card photo (front &amp; back, for every verification record) with
              a placeholder image before sharing/submitting this project. Verified accounts keep working
              normally - only the real photo content is removed. This cannot be undone.
            </Text>
            <br />
            <Popconfirm
              title="Redact all ID card photos?"
              description="This overwrites every real ID card photo with a placeholder image. This cannot be undone - do this only right before sharing the project."
              onConfirm={redactIdPhotos}
            >
              <Button danger loading={redacting} style={{ marginTop: 8 }}>
                Redact all ID card photos
              </Button>
            </Popconfirm>
          </div>
        </Space>
      </Card>

      <Modal
        title="Owner verification details"
        open={!!detail}
        onCancel={() => setDetail(null)}
        footer={null}
        width={640}
        destroyOnHidden
      >
        {detail && (
          <>
            <Space wrap style={{ marginBottom: 12 }}>
              <Image src={resolveImageUrl(detail.idFrontUrl)} width={140} alt="ID card front" />
              <Image src={resolveImageUrl(detail.idBackUrl)} width={140} alt="ID card back" />
            </Space>
            <Descriptions column={1} size="small" bordered>
              <Descriptions.Item label="Full name (entered)">{detail.fullName}</Descriptions.Item>
              <Descriptions.Item label="Citizen ID (entered)">{detail.citizenId}</Descriptions.Item>
              <Descriptions.Item label="Address (entered)">{detail.citizenAddress}</Descriptions.Item>
              <Descriptions.Item label="Bank account number">{detail.bankAccountNumber}</Descriptions.Item>
              <Descriptions.Item label="OCR - name read">{detail.ocrName || '-'}</Descriptions.Item>
              <Descriptions.Item label="OCR - citizen ID read">{detail.ocrCitizenId || '-'}</Descriptions.Item>
              <Descriptions.Item label="OCR - address read">{detail.ocrAddress || '-'}</Descriptions.Item>
              <Descriptions.Item label="Document valid">
                {detail.documentValid === null ? '-' : detail.documentValid ? 'Yes' : 'No'}
              </Descriptions.Item>
              <Descriptions.Item label="Bank account matched">
                {detail.bankMatched === null ? '-' : detail.bankMatched ? 'Yes' : 'No'}
              </Descriptions.Item>
              <Descriptions.Item label="Status">
                <Tag color={STATUS_COLOR[detail.status]}>
                  {STATUS_OPTIONS.find((o) => o.value === detail.status)?.label ?? detail.status}
                </Tag>
              </Descriptions.Item>
              {detail.rejectReason && (
                <Descriptions.Item label="Rejection reason">{detail.rejectReason}</Descriptions.Item>
              )}
            </Descriptions>
          </>
        )}
      </Modal>
    </div>
  );
}
