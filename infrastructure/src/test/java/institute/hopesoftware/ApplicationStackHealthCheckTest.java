package institute.hopesoftware;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import dev.stratospheric.cdk.ApplicationEnvironment;
import institute.hopesoftware.Network.NetworkInputParameters;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;
import software.amazon.awscdk.App;
import software.amazon.awscdk.Environment;
import software.amazon.awscdk.assertions.Template;

class ApplicationStackHealthCheckTest {
    private static final Pattern HEALTH_CHECK_PATH = Pattern.compile(
            "\\\"service\\.healthCheck\\.path\\\"\\s*:\\s*\\\"([^\\\"]+)\\\"");

    @Test
    void defaultHealthCheckTargetsExistingApiEndpoint() throws Exception {
        String healthCheckPath = defaultHealthCheckPath();
        assertEquals("/api/health", healthCheckPath);

        App app = new App();
        app.getNode().setContext("dynamoDB.enabled", false);

        ServiceConfiguration service = new ServiceConfiguration();
        service.setEnabled(true);
        service.setDockerImageTag("test");
        service.setDesiredInstances(1);
        service.setHealthCheckPath(healthCheckPath);
        service.setHealthCheckPort(8081);
        service.setSpringProfile("");

        DbConfiguration database = new DbConfiguration();
        database.setEnabled(false);
        UserPoolConfiguration userPool = new UserPoolConfiguration();
        userPool.setEnabled(false);
        VpcConfiguration vpc = new VpcConfiguration();
        vpc.setUseDefault(false);
        PinpointConfiguration pinpoint = new PinpointConfiguration();
        pinpoint.setEnabled(false);

        Environment environment = Environment.builder()
                .account("123456789012")
                .region("us-east-2")
                .build();
        ApplicationEnvironment applicationEnvironment =
                new ApplicationEnvironment("whos-the-pot", "test");

        ApplicationStack stack = new ApplicationStack(
                app,
                "ApplicationStack",
                environment,
                applicationEnvironment,
                database,
                service,
                userPool,
                vpc,
                pinpoint,
                DynamoDBConfiguration.fromContextNode(app.getNode()),
                new S3BucketConfiguration(List.of()),
                new NetworkInputParameters().withSslCertificateArn(
                        "arn:aws:acm:us-east-2:123456789012:certificate/"
                                + "00000000-0000-0000-0000-000000000000"),
                Map.of());

        Template.fromStack(stack).hasResourceProperties(
                "AWS::ElasticLoadBalancingV2::TargetGroup",
                Map.of("HealthCheckPath", "/api/health"));
    }

    private String defaultHealthCheckPath() throws IOException {
        Path workingDirectory = Path.of("").toAbsolutePath();
        Path cdkJson = workingDirectory.resolve("cdk.json");
        if (!Files.exists(cdkJson)) {
            cdkJson = workingDirectory.resolve("infrastructure").resolve("cdk.json");
        }
        assertTrue(Files.exists(cdkJson), "Could not locate infrastructure/cdk.json");

        Matcher matcher = HEALTH_CHECK_PATH.matcher(Files.readString(cdkJson));
        assertTrue(matcher.find(), "service.healthCheck.path is missing from cdk.json");
        return matcher.group(1);
    }
}
