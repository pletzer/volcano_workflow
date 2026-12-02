process MERGE2D {
    tag "${meta.id}s"

    input:
    tuple val(meta), path(batches)      // meta.id is the period

    // output the individual files rather than the directory, so that each file is published
    output:
    tuple val(meta), path("${meta.id}s/*")

    script:
    def args = task.ext.args ?: ''
    """
    source ${params.venv}/bin/activate
    merge2D.py --batches ${batches} --target-period=${meta.id} --results-dir=${meta.id}s ${args}
    """
}
