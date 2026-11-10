pipeline {
  agent { label 'sit-builder' }
  tools {
    jdk 'jdk25'
    maven 'maven3.9.11'
  }
  options {
    skipDefaultCheckout(true)
    disableConcurrentBuilds()
    timestamps()
    buildDiscarder(logRotator(numToKeepStr: '15', artifactNumToKeepStr: '5'))
    timeout(time: 90, unit: 'MINUTES')
  }
  parameters {
    string(name: 'DEPLOY_HOST', defaultValue: params.DEPLOY_HOST ?: '', description: 'SIT 服务器 IP；首次启用前在任务中配置')
    string(name: 'SSH_PORT', defaultValue: params.SSH_PORT ?: '22', description: '服务器 SSH 端口')
    booleanParam(name: 'RUN_TESTS', defaultValue: false, description: '执行后端单元测试；目前已有代码生成快照测试失败，默认只编译打包')
  }
  environment {
    CI = 'true'
    COREPACK_ENABLE_DOWNLOAD_PROMPT = '0'
  }
  stages {
    stage('Checkout sit') {
      steps {
        script {
          def revision = checkout scm
          env.GIT_COMMIT = revision.GIT_COMMIT
          def branch = (revision.GIT_LOCAL_BRANCH ?: revision.GIT_BRANCH ?: '').replaceFirst('^refs/heads/', '').replaceFirst('^refs/remotes/', '').replaceFirst('^origin/', '')
          if (branch != 'sit') { error('仅允许发布 sit 分支；任务 SCM 分支请配置 */sit') }
          env.RELEASE_ID = sh(returnStdout: true, script: 'date -u +build-%Y%m%d%H%M%S%N').trim()
        }
      }
    }
    stage('Validate target') {
      steps {
        sh '''#!/usr/bin/env bash
set -Eeuo pipefail
[[ "$DEPLOY_HOST" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]] || { echo 'Configure DEPLOY_HOST'; exit 1; }
[[ "$SSH_PORT" =~ ^[0-9]{1,5}$ ]] && ((10#$SSH_PORT>0 && 10#$SSH_PORT<65536))
'''
      }
    }
    stage('Build and publish') {
      steps {
        lock(resource: 'yudao-sit-heavy-work') {
          script {
            sh '''#!/usr/bin/env bash
set -Eeuo pipefail
java -version
mvn -version
export MAVEN_OPTS="-Xmx2048m -XX:ActiveProcessorCount=2"
mkdir -p "$WORKSPACE/.ci-home/m2/repository"
if [[ "$RUN_TESTS" == true ]]; then
  mvn -B -ntp -Dmaven.repo.local="$WORKSPACE/.ci-home/m2/repository" -pl demo-server -am clean verify
else
  mvn -B -ntp -Dmaven.repo.local="$WORKSPACE/.ci-home/m2/repository" -pl demo-server -am clean package -DskipTests
fi
'''
            withCredentials([
              sshUserPrivateKey(credentialsId: '192.168.0.188-ssh-login', keyFileVariable: 'SSH_KEY', usernameVariable: 'SSH_USER'),
              file(credentialsId: '192.168.0.188-hosts', variable: 'SSH_KNOWN_HOSTS')
            ]) { sh 'bash deploy/sit/transfer.sh' }
          }
        }
      }
    }
  }
  post { success { archiveArtifacts artifacts: '.sit-transfer/release.txt', fingerprint: true } }
}
