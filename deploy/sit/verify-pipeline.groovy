// Parse Jenkinsfiles without running their DSL or contacting Jenkins.
args.each { file ->
    new GroovyClassLoader().parseClass(new File(file))
    println "Groovy syntax passed: ${file}"
}
