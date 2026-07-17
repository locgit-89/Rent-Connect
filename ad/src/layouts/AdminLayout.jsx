import { useMemo } from 'react';
import { Layout, Menu, Avatar, Dropdown, Typography } from 'antd';
import {
  DashboardOutlined,
  UserOutlined,
  HomeOutlined,
  FlagOutlined,
  FileTextOutlined,
  HistoryOutlined,
  LogoutOutlined,
  IdcardOutlined,
} from '@ant-design/icons';
import { Link, Outlet, useLocation, useNavigate } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';

const { Header, Sider, Content } = Layout;

const MENU_ITEMS = [
  { key: '/', icon: <DashboardOutlined />, label: <Link to="/">Dashboard</Link> },
  { key: '/users', icon: <UserOutlined />, label: <Link to="/users">Users</Link> },
  { key: '/rooms', icon: <HomeOutlined />, label: <Link to="/rooms">Rooms</Link> },
  {
    key: '/reports',
    icon: <FlagOutlined />,
    label: 'Reports',
    children: [
      { key: '/reports/rooms', label: <Link to="/reports/rooms">Room reports</Link> },
      {
        key: '/reports/pending-review',
        label: <Link to="/reports/pending-review">Room approval</Link>,
      },
      { key: '/reports/comments', label: <Link to="/reports/comments">Comment reports</Link> },
      { key: '/reports/appeals', label: <Link to="/reports/appeals">Owner appeals</Link> },
    ],
  },
  {
    key: '/owner-verifications',
    icon: <IdcardOutlined />,
    label: <Link to="/owner-verifications">Owner verification</Link>,
  },
  { key: '/contracts', icon: <FileTextOutlined />, label: <Link to="/contracts">Contracts</Link> },
  { key: '/audit-logs', icon: <HistoryOutlined />, label: <Link to="/audit-logs">Audit log</Link> },
];

export default function AdminLayout() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();

  const selectedKeys = useMemo(() => {
    const path = location.pathname;
    const match = MENU_ITEMS.flatMap((item) => item.children ?? [item]).find(
      (item) => item.key === path,
    );
    return match ? [match.key] : ['/'];
  }, [location.pathname]);

  const userMenu = {
    items: [
      {
        key: 'logout',
        icon: <LogoutOutlined />,
        label: 'Log out',
        onClick: () => {
          logout();
          navigate('/login', { replace: true });
        },
      },
    ],
  };

  return (
    <Layout style={{ minHeight: '100vh' }}>
      <Sider breakpoint="lg" collapsedWidth="0">
        <div
          style={{
            height: 48,
            margin: 16,
            color: '#fff',
            fontWeight: 'bold',
            fontSize: 18,
            textAlign: 'center',
          }}
        >
          RentFull Admin
        </div>
        <Menu
          theme="dark"
          mode="inline"
          selectedKeys={selectedKeys}
          defaultOpenKeys={['/reports']}
          items={MENU_ITEMS}
        />
      </Sider>
      <Layout>
        <Header
          style={{
            background: '#fff',
            padding: '0 24px',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'flex-end',
          }}
        >
          <Dropdown menu={userMenu} placement="bottomRight">
            <div style={{ cursor: 'pointer', display: 'flex', alignItems: 'center', gap: 8 }}>
              <Avatar icon={<UserOutlined />} src={user?.avatarUrl} />
              <Typography.Text>{user?.name}</Typography.Text>
            </div>
          </Dropdown>
        </Header>
        <Content style={{ margin: 24 }}>
          <Outlet />
        </Content>
      </Layout>
    </Layout>
  );
}
