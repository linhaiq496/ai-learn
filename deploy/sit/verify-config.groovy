import org.yaml.snakeyaml.Yaml

def yaml = new Yaml()
args.each { file ->
    def config = yaml.load(new File(file).getText('UTF-8'))
    assert config instanceof Map
    println "YAML syntax passed: ${file}"
}
