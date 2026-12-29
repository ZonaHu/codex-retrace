const button = document.querySelector('.finding button');
const rerun = document.getElementById('rerun');
button.hidden = false;
button.addEventListener('click', () => {
  rerun.hidden = !rerun.hidden;
  document.querySelectorAll('[data-next]').forEach(element => {
    const previous = element.textContent;
    element.textContent = element.dataset.next;
    element.dataset.next = previous;
  });
});

const copy = document.getElementById('copy-command');
if (copy && navigator.clipboard) {
  copy.hidden = false;
  copy.addEventListener('click', async () => {
    const command = document.getElementById('install-command');
    const status = document.getElementById('copy-result');
    const en = document.documentElement.lang === 'en';
    try {
      await navigator.clipboard.writeText(command.textContent);
      status.textContent = en ? 'Copied' : '已复制';
    } catch {
      window.getSelection().selectAllChildren(command);
      status.textContent = en ? 'Press ⌘C to copy' : '按 ⌘C 复制';
    }
  });
}
