package institute.hopesoftware;

import static institute.hopesoftware.ConfigurationUtilities.makeKey;
import static institute.hopesoftware.ConfigurationUtilities.readBooleanFromContext;
import static institute.hopesoftware.ConfigurationUtilities.readIntFromContext;
import static institute.hopesoftware.ConfigurationUtilities.readStringFromContext;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import lombok.Data;
import software.constructs.Node;

@Data
public class ServiceConfiguration  {
    public final static String Key = "service";
    protected static final String KEY_ENABLED = makeKey(Key, "enabled");
    
    public final static String KEY_DOCKER_IMAGE_TAG = makeKey(Key, "dockerImageTag");
    public final static String KEY_DESIRED_INSTANCES = makeKey(Key, "desiredInstances");
    public final static String KEY_HEALTH_CHECK = makeKey(Key, "healthCheck");
    public final static String KEY_HEALTH_CHECK_PATH = makeKey (KEY_HEALTH_CHECK, "path");
    public final static String KEY_HEALTH_CHECK_PORT = makeKey (KEY_HEALTH_CHECK, "port");
    public final static String KEY_SPRING_PROFILE = makeKey(Key, "springprofile");

    private boolean enabled;
    private String dockerImageTag;
    private String springProfile;
    private String healthCheckPath;
    private Integer healthCheckPort;
    private Integer desiredInstances;

    public ServiceConfiguration () {

    }

    public static ServiceConfiguration fromContextNode(Node node) throws ConfigurationTypeException, ConfigurationValueMissingException {
        ServiceConfiguration configuration = new ServiceConfiguration();
        
        configuration.setEnabled(readBooleanFromContext(node, KEY_ENABLED));

        Logger logger = LoggerFactory.getLogger(ServiceConfiguration.class);

        if (configuration.isEnabled()) {
            var dockerImageTag = readIntFromContext(node, KEY_DOCKER_IMAGE_TAG);
            configuration.setDockerImageTag(String.valueOf(dockerImageTag));
            configuration.setDesiredInstances(readIntFromContext(node, KEY_DESIRED_INSTANCES));

            configuration.setHealthCheckPath(readStringFromContext(node, KEY_HEALTH_CHECK_PATH));

            configuration.setHealthCheckPort(readIntFromContext(node, KEY_HEALTH_CHECK_PORT));

            try {
                configuration.setSpringProfile(readStringFromContext(node, KEY_SPRING_PROFILE));
                logger.info("Spring profile set to {}", configuration.getSpringProfile());
            }
            catch (ConfigurationValueMissingException ex) {
                logger.info("No spring profile present in cdk deploy command; setting value to empty string");
                configuration.setSpringProfile("");
            }
        }
        return configuration;
    }
}
