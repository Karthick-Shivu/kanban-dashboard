
pipeline {
    agent any

    environment {
        DOCKER_IMAGE = 'karthick1727/react-dashboard'
        DOCKER_CREDENTIALS = 'dockerhub-credentials'
        APP_CONTAINER = 'react-dashboard'
        APP_PORT = '8081'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    def image = docker.build(
                        "${DOCKER_IMAGE}:${BUILD_NUMBER}"
                    )

                    image.tag('latest')
                }
            }
        }

        stage('Push to Docker Hub') {
            steps {
                script {
                    docker.withRegistry('', DOCKER_CREDENTIALS) {
                        docker.image("${DOCKER_IMAGE}:${BUILD_NUMBER}").push()
                        docker.image("${DOCKER_IMAGE}:latest").push()
                    }
                }
            }
        }

        stage('Deploy to EC2') {
            steps {
                sh '''
                    set -eu

                    NEW_IMAGE="${DOCKER_IMAGE}:${BUILD_NUMBER}"

                    echo "Saving current deployment..."

                    OLD_IMAGE=$(docker inspect \
                        --format='{{.Config.Image}}' "$APP_CONTAINER")

                    echo "Current image: $OLD_IMAGE"
                    echo "New image: $NEW_IMAGE"

                    echo "Pulling new image..."
                    docker pull "$NEW_IMAGE"

                    echo "Stopping old container..."
                    docker rm -f "$APP_CONTAINER"

                    rollback() {
                        echo "Deployment failed. Rolling back..."

                        docker rm -f "$APP_CONTAINER" || true

                        docker run -d \
                            --name "$APP_CONTAINER" \
                            --restart unless-stopped \
                            --memory="256m" \
                            --cpus="0.5" \
                            -p "$APP_PORT:8080" \
                            "$OLD_IMAGE"

                        exit 1
                    }

                    echo "Starting new container..."

                    if ! docker run -d \
                        --name "$APP_CONTAINER" \
                        --restart unless-stopped \
                        --memory="256m" \
                        --cpus="0.5" \
                        -p "$APP_PORT:8080" \
                        "$NEW_IMAGE"; then
                        rollback
                    fi

                    echo "Waiting for application health..."

                    HEALTHY=false

                    for i in $(seq 1 30); do
                        STATUS=$(docker inspect \
                            --format='{{.State.Health.Status}}' \
                            "$APP_CONTAINER" 2>/dev/null || echo "missing")

                        if [ "$STATUS" = "healthy" ]; then
                            HEALTHY=true
                            break
                        fi

                        if [ "$STATUS" = "unhealthy" ] || [ "$STATUS" = "missing" ]; then
                            break
                        fi

                        sleep 5
                    done

                    if [ "$HEALTHY" != "true" ]; then
                        docker logs "$APP_CONTAINER" || true
                        rollback
                    fi

                    echo "Deployment successful!"
                    docker ps --filter "name=$APP_CONTAINER"
                '''
            }
        }
    }

    post {
        always {
            sh 'docker logout || true'
        }

        success {
            echo 'CI/CD pipeline and deployment completed successfully!'
        }

        failure {
            echo 'Pipeline or deployment failed. Check the console output.'
        }
    }
}
