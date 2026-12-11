const assert = require('node:assert/strict');
const Module = require('node:module');
const originalLoad = Module._load;
Module._load = function (name, ...args) {
  if (name === '@mariozechner/pi-tui') return { truncateToWidth: s => s, Input: class {}, Key: { shift: s => s }, matchesKey: (a, b) => a === b };
  return originalLoad.call(this, name, ...args);
};
const { default: extension, classify } = require(process.argv[2]);
const { createQueueEditorState, handleQueueEditorInput } = require(require('node:path').join(require('node:path').dirname(process.argv[2]), 'screens/queue-editor.js'));
const pause = () => new Promise(resolve => setTimeout(resolve, 20));
(async () => {
  let busy = true;
  let reply = 'STEER';
  let resolveModel;
  const sent = [], handlers = {}, notifications = [];
  const pi = { on(name, fn) { handlers[name] = fn; }, registerCommand(name, value) { handlers[name] = value.handler; }, sendUserMessage(...args) { sent.push(args); busy = true; } };
  const ctx = { hasUI: true, isIdle: () => !busy,
    sessionManager: { buildContextEntries: () => [{ type:'message', message:{ role:'user', content:'prior task' } }] },
    modelRegistry: { find: () => ({}), streamSimple: () => ({ result: () => reply === 'DELAY' ? new Promise(r => { resolveModel = r; }) : Promise.resolve({ stopReason:'stop', content:[{ type:'text', text:reply }] }) }) },
    ui: { setWidget(){}, notify(message){ notifications.push(message); }, setEditorText(){} } };
  const queue = createQueueEditorState([{id:'a', text:'first', mode:'followUp'}, {id:'b', text:'second', mode:'followUp'}]);
  handleQueueEditorInput(queue, 'tab');
  assert.equal(queue.items[0].mode, 'steer');
  handleQueueEditorInput(queue, 'j');
  assert.deepEqual(queue.items.map(item => item.id), ['b', 'a']);
  handleQueueEditorInput(queue, 'd');
  assert.deepEqual(handleQueueEditorInput(queue, 'return').items.map(item => item.id), ['b']);
  assert.equal(await classify(ctx, 'stop'), 'steer');
  reply = 'maybe'; assert.equal(await classify(ctx, 'later'), 'followUp');
  ctx.modelRegistry.find = () => undefined; assert.equal(await classify(ctx, 'later'), 'followUp');
  ctx.modelRegistry.find = () => { throw new Error('registry failed'); }; assert.equal(await classify(ctx, 'later'), 'followUp');
  ctx.modelRegistry.find = () => ({});
  extension(pi); handlers.session_start({}, ctx);
  reply = 'STEER'; const img = { type:'image', data:'abc', mimeType:'image/png' };
  await handlers.input({ source:'interactive', text:'stop now', images:[img] }, ctx); await pause();
  assert.equal(sent.length, 1); assert.deepEqual(sent[0], [[{ type:'text', text:'stop now' },img], { deliverAs:'steer' }]);
  reply = 'FOLLOW_UP'; await handlers.input({ source:'interactive', text:'then test' }, ctx); await pause(); assert.equal(sent.length, 1);
  assert.deepEqual(handlers.session_before_switch({}, ctx), {cancel:true});
  busy = false; handlers.agent_settled({}, ctx); await pause(); assert.equal(sent.length, 2); assert.equal(sent[1][0], 'then test');
  reply = 'DELAY'; const pending = handlers.input({ source:'interactive', text:'later' }, ctx); await pause();
  busy = false; handlers.agent_settled({}, ctx);
  resolveModel({ stopReason:'stop', content:[{ type:'text', text:'FOLLOW_UP' }] }); await pending; await pause();
  assert.equal(sent.length, 3); assert.equal(sent[2][0], 'later');
  assert.deepEqual(await handlers.input({ source:'interactive', text:'/settings' }, ctx), {action:'continue'});
  console.log('auto-queue fixtures passed');
})().catch(error => { console.error(error); process.exitCode = 1; });
