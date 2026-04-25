package institute.hopesoftware;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import software.constructs.Node;

public class S3BucketConfiguration {

    private List<BucketConfiguration> buckets;

    public S3BucketConfiguration(List<BucketConfiguration> buckets) {
        this.buckets = buckets;
    }

    public List<BucketConfiguration> getBuckets() {
        return buckets;
    }

    public static class BucketConfiguration {
        private String name;
        private boolean retainIfBucketRemoved;
        private boolean blockPublicAccess;

        public BucketConfiguration(String name, boolean retainIfBucketRemoved, boolean blockPublicAccess) {
            this.name = name;
            this.retainIfBucketRemoved = retainIfBucketRemoved;
            this.blockPublicAccess = blockPublicAccess;
        }

        public String getName() {
            return name;
        }

        public boolean isRetainIfBucketRemoved() {
            return retainIfBucketRemoved;
        }

        public boolean isBlockPublicAccess() {
            return blockPublicAccess;
        }
    }

    @SuppressWarnings("unchecked")
    public static S3BucketConfiguration fromContextNode(Node node)
            throws ConfigurationTypeException {

        Object bucketsValue = node.tryGetContext("s3.buckets");

        if (bucketsValue == null) {
            return new S3BucketConfiguration(new ArrayList<>());
        }

        if (!(bucketsValue instanceof List)) {
            throw new ConfigurationTypeException("s3.buckets", "List", bucketsValue);
        }

        List<Object> rawList = (List<Object>) bucketsValue;
        List<BucketConfiguration> buckets = new ArrayList<>();

        for (int i = 0; i < rawList.size(); i++) {

            Object obj = rawList.get(i);

            if (!(obj instanceof Map)) {
                throw new ConfigurationTypeException(
                        String.format("s3.buckets[%d]", i),
                        "Map/Object",
                        obj);
            }

            Map<String, Object> map = (Map<String, Object>) obj;

            String name = (String) map.get("name");
            boolean retain = Boolean.TRUE.equals(map.get("retainIfBucketRemoved"));
            boolean blockPublic = Boolean.TRUE.equals(map.get("blockPublicAccess"));

            buckets.add(new BucketConfiguration(name, retain, blockPublic));
        }

        return new S3BucketConfiguration(buckets);
    }
}