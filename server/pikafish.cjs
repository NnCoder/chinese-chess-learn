const {spawn} = require('node:child_process')
const {createInterface} = require('node:readline')
const path = require('node:path')
const fs = require('node:fs')
const {start, moves, play} = require('./engine.js')

const binaries = {
  win32: 'Pikafish-Windows-x86-64-universal.exe',
  linux: 'Pikafish-Linux-x86-64-universal',
  darwin: 'Pikafish-MacOS-universal',
}
const binary = path.resolve(process.env.PIKAFISH_PATH ||
  path.join(__dirname, '../.build-tools/pikafish', binaries[process.platform] || 'pikafish'))
const available = fs.existsSync(binary)

function square(i) {
  return String.fromCharCode(97 + i % 9) + (9 - Math.floor(i / 9))
}
function decode(text) {
  if (!/^[a-i][0-9][a-i][0-9]$/.test(text)) throw Error('Invalid UCI move')
  return [0, 2].map(i => (9 - Number(text[i+1])) * 9 + text.charCodeAt(i) - 97)
}

function position(line) {
  if (!Array.isArray(line) || line.length >= 240) throw Error('棋局参数无效')
  let board = start
  const history = []
  for (const [i, move] of line.entries()) {
    if (!Array.isArray(move) || move.length !== 2 ||
        !moves(board, i % 2 ? -1 : 1).some(([a,b]) => a === move[0] && b === move[1])) {
      throw Error('棋局参数无效')
    }
    history.push(square(move[0]) + square(move[1]))
    board = play(board,move)
  }
  const legal = moves(board, line.length % 2 ? -1 : 1)
  if (!legal.length) throw Error('棋局参数无效')
  return {legal, command: 'position startpos' + (history.length ? ' moves ' + history.join(' ') : '')}
}

// One isolated UCI process per request. The HTTP handler limits concurrency.
async function analyze({line,level},signal) {
  if (![3,4].includes(level)) throw Error('棋局参数无效')
  const {legal,command} = position(line)
  signal.throwIfAborted()
  const engine = spawn(binary, [], {
    cwd: path.dirname(binary), windowsHide: true, stdio: ['pipe','pipe','ignore'], signal,
  })
  const output = createInterface({input:engine.stdout})
  engine.on('error', () => output.close())
  engine.stdin.on('error', () => output.close())
  let depth = 0
  let evaluation
  let pv = []
  try {
    engine.stdin.write('uci\n')
    for await (const text of output) {
      if (text === 'uciok') engine.stdin.write('isready\n')
      if (text === 'readyok') {
        engine.stdin.write(command + '\ngo movetime ' + (level === 4 ? 650 : 180) + '\n')
      }
      const info = /^info depth (\d+) .*score (cp|mate) (-?\d+) .* pv (.+)/.exec(text)
      if (info) {
        depth = Number(info[1])
        evaluation = {unit:info[2], value:Number(info[3])}
        pv = info[4].trim().split(/\s+/).slice(0, 6).map(decode)
      }
      if (text.startsWith('bestmove ')) {
        const move = decode(text.split(' ')[1])
        if (!legal.some(([a,b]) => a === move[0] && b === move[1])) throw Error('Illegal move')
        if (!pv.length || pv[0][0] !== move[0] || pv[0][1] !== move[1]) pv = [move]
        return {move, depth, evaluation, pv}
      }
    }
    throw Error('Pikafish exited')
  } finally {
    output.close()
    engine.kill()
  }
}
module.exports = {available, analyze}
