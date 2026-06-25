# Semaphore cookbook

Remove temporary files:

```bash
docker exec semaphore-labs-runner-01-1 sh -c 'rm -rf $SEMAPHORE_TMP_PATH/*'

docker exec semaphore-labs-runner-01-1 sh -c \
  'find $SEMAPHORE_TMP_PATH -type f -iname '\''requirements*.md5'\'' -delete -print'
```
