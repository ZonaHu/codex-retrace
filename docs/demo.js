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
