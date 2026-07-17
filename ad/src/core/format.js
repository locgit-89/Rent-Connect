export function formatVnd(amount) {
  if (amount === null || amount === undefined) return '-';
  return `${new Intl.NumberFormat('vi-VN').format(amount)}đ`;
}

export function formatDateTime(iso) {
  if (!iso) return '-';
  return new Date(iso).toLocaleString('en-US');
}

export function formatDate(iso) {
  if (!iso) return '-';
  return new Date(iso).toLocaleDateString('en-US');
}
