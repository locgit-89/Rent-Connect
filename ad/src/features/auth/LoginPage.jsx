import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { Card, Form, Input, Button, Typography, Alert, Space } from 'antd';
import { authApi } from './authApi';
import { useAuth } from '../../context/AuthContext';

const { Title, Text } = Typography;

/** A1 - đăng nhập admin: nhập SĐT -> nhận mã OTP mock hiển thị ngay trên màn
 * hình (giống H5/H7 app thường, không gửi SMS thật) -> xác nhận. Nếu tài
 * khoản không có quyền admin thì chặn ngay tại đây, không cho vào Dashboard. */
export default function LoginPage() {
  const navigate = useNavigate();
  const { login } = useAuth();

  const [step, setStep] = useState('phone'); // 'phone' | 'otp'
  const [pendingToken, setPendingToken] = useState(null);
  const [mockOtp, setMockOtp] = useState(null);
  const [error, setError] = useState(null);
  const [loading, setLoading] = useState(false);

  const requestOtp = async ({ phone }) => {
    setError(null);
    setLoading(true);
    try {
      const challenge = await authApi.login(phone);
      setPendingToken(challenge.pendingToken);
      setMockOtp(challenge.otpCode);
      setStep('otp');
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  const verifyOtp = async ({ code }) => {
    setError(null);
    setLoading(true);
    try {
      const result = await authApi.verifyOtp(pendingToken, code);
      if (!result.matched) {
        if (result.maxAttemptsReached) {
          setError('You have exceeded the allowed number of attempts, please log in again.');
          setStep('phone');
          setPendingToken(null);
          setMockOtp(null);
        } else {
          setError(`Incorrect OTP code (attempt ${result.attempts}/${result.maxAttempts}).`);
        }
        return;
      }
      if (!result.auth.user.admin) {
        setError('This account does not have access to the admin dashboard.');
        setStep('phone');
        setPendingToken(null);
        setMockOtp(null);
        return;
      }
      login(result.auth);
      navigate('/', { replace: true });
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div
      style={{
        minHeight: '100vh',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        background: '#f0f2f5',
      }}
    >
      <Card style={{ width: 380 }}>
        <Title level={3} style={{ textAlign: 'center', marginBottom: 24 }}>
          RentFull Admin
        </Title>

        {error && (
          <Alert
            type="error"
            message={error}
            style={{ marginBottom: 16 }}
            showIcon
          />
        )}

        {step === 'phone' ? (
          <Form layout="vertical" onFinish={requestOtp}>
            <Form.Item
              label="Phone number"
              name="phone"
              rules={[{ required: true, message: 'Please enter your phone number' }]}
            >
              <Input placeholder="09xxxxxxxx" autoFocus />
            </Form.Item>
            <Button type="primary" htmlType="submit" block loading={loading}>
              Get OTP code
            </Button>
          </Form>
        ) : (
          <Form layout="vertical" onFinish={verifyOtp}>
            <Space direction="vertical" style={{ width: '100%', marginBottom: 16 }}>
              <Text type="secondary">
                OTP code (simulated, no real SMS sent):
              </Text>
              <Text strong style={{ fontSize: 24 }}>
                {mockOtp}
              </Text>
            </Space>
            <Form.Item
              label="Enter OTP code"
              name="code"
              rules={[{ required: true, message: 'Please enter the OTP code' }]}
            >
              <Input placeholder="Enter the OTP code above" autoFocus />
            </Form.Item>
            <Button type="primary" htmlType="submit" block loading={loading}>
              Confirm
            </Button>
            <Button
              type="link"
              block
              onClick={() => {
                setStep('phone');
                setError(null);
              }}
            >
              Use a different phone number
            </Button>
          </Form>
        )}
      </Card>
    </div>
  );
}
