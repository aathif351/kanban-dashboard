
pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    environment {
        IMAGE_REPO = 'amed351/kanban-dashboard'
        DOCKER_NETWORK = 'kanban-app-net'
        NGINX_CONF = '/opt/kanban-deploy/nginx.conf'
        NGINX_PROXY = 'kanban-proxy'
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Checking out application source'

                git branch: 'main',
                    url: 'https://github.com/aathif351/kanban-dashboard.git'

                script {
                    env.IMAGE_TAG = sh(
                        script: 'git rev-parse --short HEAD',
                        returnStdout: true
                    ).trim()

                    echo "Building image tag: ${env.IMAGE_TAG}"
                }
            }
        }

        stage('Docker Build') {
            steps {
                echo 'Building Docker image'

                sh '''
                    set -e
                    docker build -t "$IMAGE_REPO:$IMAGE_TAG" .
                '''
            }
        }

        stage('Registry Login and Push') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'docker-cred',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x
                        set -e

                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        echo "$DOCKERHUB_TOKEN" |
                            docker login \
                            --username "$DOCKERHUB_USER" \
                            --password-stdin

                        docker push "$IMAGE_REPO:$IMAGE_TAG"
                    '''
                }

                echo 'Image pushed successfully'
            }
        }

        stage('Detect Active Environment') {
            steps {
                script {
                    env.ACTIVE_ENV = sh(
                        script: '''
                            set -e

                            if grep -q 'server kanban-blue:8080;' "$NGINX_CONF"; then
                                echo blue
                            elif grep -q 'server kanban-green:8080;' "$NGINX_CONF"; then
                                echo green
                            else
                                echo "Cannot identify active environment" >&2
                                exit 1
                            fi
                        ''',
                        returnStdout: true
                    ).trim()

                    env.TARGET_ENV =
                        env.ACTIVE_ENV == 'blue' ? 'green' : 'blue'

                    env.TARGET_PORT =
                        env.TARGET_ENV == 'blue' ? '8081' : '8082'

                    echo "Current active: ${env.ACTIVE_ENV}"
                    echo "New deployment target: ${env.TARGET_ENV}"
                }
            }
        }

        stage('Deploy to Inactive Environment') {
            steps {
                echo 'Deploying new image to inactive environment'

                sh '''
                    set -e

                    CONTAINER="kanban-$TARGET_ENV"

                    echo "Pulling new image"
                    docker pull "$IMAGE_REPO:$IMAGE_TAG"

                    echo "Removing old inactive environment container"
                    docker rm -f "$CONTAINER" 2>/dev/null || true

                    echo "Starting new container"

                    docker run -d \
                        --name "$CONTAINER" \
                        --network "$DOCKER_NETWORK" \
                        -p "$TARGET_PORT:8080" \
                        --memory="512m" \
                        --cpus="0.5" \
                        --restart unless-stopped \
                        "$IMAGE_REPO:$IMAGE_TAG"
                '''
            }
        }

        stage('Inactive Environment Health Check') {
            steps {
                echo 'Checking new environment health'

                sh '''
                    set -e

                    CONTAINER="kanban-$TARGET_ENV"

                    for i in $(seq 1 30); do

                        RUNNING=$(docker inspect \
                            -f '{{.State.Running}}' "$CONTAINER" 2>/dev/null || echo false)

                        HEALTH=$(docker inspect \
                            -f '{{.State.Health.Status}}' "$CONTAINER" 2>/dev/null || echo unknown)

                        if [ "$RUNNING" = "true" ] &&
                           [ "$HEALTH" = "healthy" ] &&
                           curl -fsS "http://localhost:$TARGET_PORT/" >/dev/null; then

                            echo "$CONTAINER is healthy"
                            exit 0
                        fi

                        echo "Attempt $i: waiting for container health"
                        sleep 5
                    done

                    echo "New environment health check failed"
                    exit 1
                '''
            }
        }

        stage('Switch Nginx Traffic') {
            steps {
                script {
                    // Preserve the current routing for rollback.
                    sh '''
                        set -e
                        cp "$NGINX_CONF" "$WORKSPACE/nginx.conf.backup"
                        touch "$WORKSPACE/switch_attempted"
		'''
                }

                sh '''
                    set -e

                    echo "Switching traffic from $ACTIVE_ENV to $TARGET_ENV"

                    # Generate the new configuration.
                    sed "s/server kanban-$ACTIVE_ENV:8080;/server kanban-$TARGET_ENV:8080;/" \
                        "$NGINX_CONF" > "$WORKSPACE/nginx.conf.new"

                    grep -q "server kanban-$TARGET_ENV:8080;" \
                        "$WORKSPACE/nginx.conf.new"

                    # Write into the existing bind-mounted file.
                    cat "$WORKSPACE/nginx.conf.new" > "$NGINX_CONF"

                    echo "Validating Nginx configuration"
                    docker exec "$NGINX_PROXY" nginx -t

                    echo "Reloading Nginx"
                    docker exec "$NGINX_PROXY" nginx -s reload
                '''
            }
        }

        stage('Production Health Check') {
            steps {
                echo 'Validating public application endpoint'

                sh '''
                    set -e
                    for i in $(seq 1 10); do
                        if curl -fsS http://localhost/ >/dev/null; then
                            echo "Production application is responding"
                            exit 0
                        fi

                        echo "Attempt $i failed. Retrying..."
                        sleep 3
                    done

                    echo "Production health check failed"
                    exit 1
                '''
            }
        }
    }

    post {

        success {
            echo 'BLUE-GREEN deployment completed successfully!'
            echo "Active environment: ${env.TARGET_ENV}"
            echo "Image: ${env.IMAGE_REPO}:${env.IMAGE_TAG}"
        }

        failure {
            script {
                if (fileExists('switch_attempted') &&
                    fileExists('nginx.conf.backup')) {

                    echo 'Deployment failed. Restoring previous Nginx routing.'

                    sh '''
                        set +e

                        cat "$WORKSPACE/nginx.conf.backup" > "$NGINX_CONF"

                        if docker exec "$NGINX_PROXY" nginx -t; then

                            docker exec "$NGINX_PROXY" nginx -s reload

                            echo "Previous routing restored"

                            curl -fsS http://localhost/ >/dev/null &&
                                echo "Previous production endpoint is responding" ||
                                echo "WARNING: Previous endpoint verification failed"

                        else
                            echo "ERROR: Restored Nginx configuration is invalid"
                        fi
                    '''

                } else {
                    echo 'Failure occurred before traffic switching.'
                    echo 'Existing active environment was not changed.'
                }
            }
        }
always {
    sh '''
        rm -f \
            "$WORKSPACE/switch_attempted" \
            "$WORKSPACE/nginx.conf.backup" \
            "$WORKSPACE/nginx.conf.new"
    '''
}
    }
}
