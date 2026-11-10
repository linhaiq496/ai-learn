// Disposable local Docker checks. Does not connect to the remote SIT server.
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');
const backend = path.resolve(__dirname, '../..');
const parent = path.dirname(backend);
const h5 = path.join(parent, 'yudao-template-project-min-font');
const admin = path.join(parent, 'my-awesome-font-project');
const stamp = Date.now().toString();
const runner = `yudao-sit-check-${stamp}`;
const nginx = `${runner}-nginx`;
const volume = `${runner}-site`;
const output = path.join(backend, '.verification', stamp);
fs.mkdirSync(output, { recursive: true });
function docker(args) { return execFileSync('docker', args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], maxBuffer: 8 * 1024 * 1024 }); }
let runnerStarted = false, nginxStarted = false;
try {
  docker(['volume', 'create', volume]);
  docker(['run', '-d', '--name', runner,
    '--mount', `type=bind,source=${backend},target=/projects/backend,readonly`,
    '--mount', `type=bind,source=${h5},target=/projects/h5,readonly`,
    '--mount', `type=bind,source=${admin},target=/projects/admin,readonly`,
    '--mount', `type=volume,source=${volume},target=/srv/yudao-sit`,
    'maven:3.9.11-eclipse-temurin-25', 'sleep', '900']);
  runnerStarted = true;
  docker(['run', '-d', '--name', nginx, '--network', `container:${runner}`,
    '--mount', `type=volume,source=${volume},target=/srv/yudao-sit,readonly`,
    '--mount', `type=bind,source=${path.join(h5, 'deploy/sit/nginx.conf')},target=/etc/nginx/conf.d/h5.conf,readonly`,
    '--mount', `type=bind,source=${path.join(admin, 'deploy/sit/nginx.conf')},target=/etc/nginx/conf.d/admin.conf,readonly`,
    'nginx:1.28.0-alpine']);
  nginxStarted = true;
  const nginxCheck = docker(['exec', nginx, 'nginx', '-t']);
  fs.writeFileSync(path.join(output, 'nginx.txt'), nginxCheck);
  const result = docker(['exec', '-e', 'SIT_DISPOSABLE_VERIFY=1', runner, 'bash', '/projects/backend/deploy/sit/verify-static.sh']);
  fs.writeFileSync(path.join(output, 'static.txt'), result);
  console.log(result);
  const backendResult = docker(['exec', '-e', 'SIT_DISPOSABLE_VERIFY=1', runner, 'bash', '/projects/backend/deploy/sit/verify-backend.sh']);
  fs.writeFileSync(path.join(output, 'backend.txt'), backendResult);
  console.log(backendResult);
  const transferResult = docker(['exec', '-e', 'SIT_DISPOSABLE_VERIFY=1', runner, 'bash', '/projects/backend/deploy/sit/verify-transfer.sh']);
  fs.writeFileSync(path.join(output, 'transfer.txt'), transferResult);
  console.log(transferResult);
  console.log(`Verification saved: ${output}`);
} catch (error) {
  const details = String(error.stdout || '') + '\n' + String(error.stderr || '') + '\n' + error.message;
  fs.writeFileSync(path.join(output, 'failure.txt'), details);
  console.error(details);
  process.exitCode = 1;
} finally {
  if (nginxStarted) docker(['rm', '-f', nginx]);
  if (runnerStarted) docker(['rm', '-f', runner]);
  docker(['volume', 'rm', volume]);
}
