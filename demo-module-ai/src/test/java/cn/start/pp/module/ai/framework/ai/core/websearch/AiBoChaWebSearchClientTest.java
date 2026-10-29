package cn.start.pp.module.ai.framework.ai.core.websearch;

import cn.start.pp.framework.common.util.json.JsonUtils;
import cn.start.pp.module.ai.framework.ai.core.webserch.AiWebSearchRequest;
import cn.start.pp.module.ai.framework.ai.core.webserch.AiWebSearchResponse;
import cn.start.pp.module.ai.framework.ai.core.webserch.bocha.AiBoChaWebSearchClient;
import org.junit.jupiter.api.Disabled;
import org.junit.jupiter.api.Test;

/**
 * {@link AiBoChaWebSearchClient} 集成测试类
 *
 * @author 芋道源码
 */
public class AiBoChaWebSearchClientTest {

    private final AiBoChaWebSearchClient webSearchClient = new AiBoChaWebSearchClient(
            "REDACTED_CREDENTIAL");

    @Test
    @Disabled
    public void testSearch() {
        AiWebSearchRequest request = new AiWebSearchRequest()
                .setQuery("阿里巴巴")
                .setCount(3);
        AiWebSearchResponse response = webSearchClient.search(request);
        System.out.println(JsonUtils.toJsonPrettyString(response));
    }

}