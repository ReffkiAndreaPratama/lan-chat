/* LAN Chat - logika */
(function () {
  'use strict';

  const NAME_KEY = 'lanChatName';
  const state = { lastId: 0, name: '', timer: null };

  const $ = (sel) => document.querySelector(sel);
  const messagesEl = $('#messages');

  let toastTimer = null;
  function toast(message, isError) {
    const el = $('#toast');
    el.textContent = message;
    el.classList.toggle('error', !!isError);
    el.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('show'), 2400);
  }

  function askName() {
    const current = localStorage.getItem(NAME_KEY) || '';
    const input = prompt('Nama kamu di chat rumah:', current || '');
    if (input && input.trim()) {
      state.name = input.trim().slice(0, 24);
      localStorage.setItem(NAME_KEY, state.name);
      $('#nameLabel').textContent = state.name;
    }
  }

  function nearBottom() {
    return messagesEl.parentElement.scrollHeight - messagesEl.parentElement.scrollTop - messagesEl.parentElement.clientHeight < 120;
  }

  function renderMessage(msg) {
    const wrap = document.createElement('div');
    const mine = msg.name === state.name;
    wrap.className = 'msg' + (mine ? ' mine' : '');
    wrap.innerHTML = `<span class="meta">${escapeHtml(msg.name)} · ${escapeHtml(msg.time)}</span>
      <span class="bubble">${escapeHtml(msg.text)}</span>`;
    const stick = nearBottom();
    messagesEl.appendChild(wrap);
    if (stick || mine) messagesEl.parentElement.scrollTop = messagesEl.parentElement.scrollHeight;
  }

  function escapeHtml(s) {
    return String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({
      '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
    }[c]));
  }

  async function poll() {
    try {
      const res = await fetch('/api/messages?after=' + state.lastId, { cache: 'no-store' });
      if (!res.ok) throw new Error('HTTP ' + res.status);
      const data = await res.json();
      (data.messages || []).forEach((msg) => {
        renderMessage(msg);
        state.lastId = Math.max(state.lastId, Number(msg.id) || 0);
      });
    } catch (err) {
      // diam - coba lagi di poll berikutnya
    }
  }

  $('#chatForm').addEventListener('submit', async (e) => {
    e.preventDefault();
    const input = $('#chatInput');
    const text = input.value.trim();
    if (!text) return;
    if (!state.name) askName();
    input.value = '';
    try {
      const res = await fetch('/api/messages', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: state.name || 'Anonim', text }),
      });
      if (!res.ok) {
        const data = await res.json().catch(() => ({}));
        throw new Error(data.message || 'HTTP ' + res.status);
      }
      poll();
    } catch (err) {
      toast('Gagal mengirim: ' + err.message, true);
      input.value = text;
    }
  });

  $('#nameBtn').addEventListener('click', askName);

  $('#clearBtn').addEventListener('click', async () => {
    if (!confirm('Hapus semua pesan di chat rumah?')) return;
    try {
      await fetch('/api/messages', { method: 'DELETE' });
      messagesEl.innerHTML = '<div class="system-line">pesan dibersihkan</div>';
      state.lastId = 0;
      poll();
    } catch (err) {
      toast('Gagal menghapus', true);
    }
  });

  // init
  state.name = localStorage.getItem(NAME_KEY) || '';
  if (!state.name) askName();
  $('#nameLabel').textContent = state.name || '?';
  poll();
  state.timer = setInterval(poll, 1500);
})();
