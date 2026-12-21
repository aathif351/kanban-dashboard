pipeline {
    agent any
    stages {
        stage('checkout') {
                 steps {
                        echo 'Starting gitHub checkout..'
                        git branch: 'main',
                                url: 'https://github.com/aathif351/kanban-dashboard.git'
            }
        }
        stage('docker build + tag'){
                steps {
                        echo 'Building Docker Image'
                        sh 'docker build -t amed351/kanban-dashboard:$(git rev-parse --short HEAD) .'

           }
        }
        stage('registry login + push'){
                steps {
                        echo 'Starting Docker Hub login and push'
                        withCredentials([
                                usernamePassword(
                                        credentialsId: 'docker-cred',
                                        usernameVariable: 'DOCKERHUB_USER',
                                        passwordVariable: 'DOCKERHUB_TOKEN'
                                )
                        ])
                        {
                        sh '''
    set +x
    set -e
    trap 'docker logout >/dev/null 2>&1 || true' EXIT

    echo "$DOCKERHUB_TOKEN" | docker login --username "$DOCKERHUB_USER" --password-stdin
    docker push amed351/kanban-dashboard:$(git rev-parse --short HEAD)
'''
                        }
                echo 'Docker Image pushed successfully'
         }
      }
      stage('Deploy to EC2') {
                steps {
                        echo 'Deploying application to EC2'
                        sh '''
                        set -e
                        rm -f .deployment_started .old_container_found
                        echo "Pulling image"
                        docker pull amed351/kanban-dashboard:$(git rev-parse --short HEAD)
                        if docker container inspect kanban-app >/dev/null 2>&1; then
                            touch .old_container_found
                        fi
                        touch .deployment_started
                        docker rm -f kanban-app-previous 2>/dev/null || true
                        if docker container inspect kanban-app >/dev/null 2>&1; then
                                docker stop kanban-app
                                docker rename kanban-app kanban-app-previous
                        fi

                        docker run -d \
                                --name kanban-app \
                                -p 80:80 \
                                --memory="512m" \
                                --cpus="0.5" \
                                --restart unless-stopped \
                                amed351/kanban-dashboard:$(git rev-parse --short HEAD)
                        echo "Deployment command completed"
                        '''
        }
     }
     stage('Health Check') {
                steps {
                        echo 'Checking application health'
                        sh '''
                        set -e
                        echo "TEST: Simulating health check failure"
                        exit 1
                        for i in $(seq 1 10); do
                                if docker container inspect kanban-app >/dev/null 2>&1 &&
                                   [ "$(docker inspect -f '{{.State.Running}}' kanban-app)" = "true" ] &&
                                   [ "$(docker inspect -f '{{.State.Health.Status}}' kanban-app)" = "healthy" ] &&
                                   curl -fsS http://localhost/ > /dev/null; then
                                        echo "Application is responding successfully"
                                        exit 0
                                fi
                                echo "Attempt $i failed. Retrying in 5 seconds..."
                                sleep 5
                        done
                         echo "Health check failed"
                         exit 1
                        '''
                }
     }
  }

post {

failure {
sh '''
    set +e

    if [ ! -f .deployment_started ]; then
        echo "Deployment was not started. No rollback required."
        exit 0
    fi

    if [ -f .old_container_found ]; then

        if docker container inspect kanban-app-previous >/dev/null 2>&1; then
            echo "Restoring previous application"

            docker rm -f kanban-app 2>/dev/null || true

            if docker rename kanban-app-previous kanban-app &&
                docker start kanban-app; then
                    echo "Previous application restored"
            else
                    echo "ERROR: Previous application restoration failed"
            fi

        else
            echo "ERROR: Previous container unavailable"
        fi

    else
        echo "No previous deployment existed. Removing failed container."
        docker rm -f kanban-app 2>/dev/null || true
    fi
'''
}

    success {
        echo 'Pipeline completed successfully and webhook configured!'
    }
}
}
