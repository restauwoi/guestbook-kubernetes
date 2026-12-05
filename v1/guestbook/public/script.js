const form = document.querySelector('#guestbook-form');
const input = document.querySelector('#guestbook-entry');
const button = form.querySelector('button');
const list = document.querySelector('#guestbook-entries');
const status = document.querySelector('#form-status');

async function listEntries() {
  const response = await fetch('entries');
  if (!response.ok) throw new Error('Could not load messages.');
  const entries = await response.json();
  const items = (entries.length ? entries : ['Be the first to leave a message.']).map((message) => {
    const item = document.createElement('li');
    item.textContent = message;
    return item;
  });
  list.replaceChildren(...items);
}

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  const message = input.value.trim();
  if (!message) {
    status.textContent = 'Enter a message first.';
    input.focus();
    return;
  }
  button.disabled = true;
  status.textContent = 'Saving...';
  try {
    const response = await fetch('entries', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ message }),
    });
    if (!response.ok) throw new Error('Could not save your message. Please try again.');
    input.value = '';
    status.textContent = 'Message saved.';
    await listEntries().catch(() => { status.textContent = 'Message saved. Refresh to see it.'; });
  } catch (error) {
    status.textContent = error.message;
  } finally {
    button.disabled = false;
  }
});

listEntries().catch((error) => { status.textContent = error.message; });
