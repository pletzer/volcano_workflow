process MERGE2D {
    tag "${period}s"
    publishDir "${params.outdir}/2D", mode: 'copy'

    input:
    tuple val(period), path(batches)

    // output the individual files rather than the directory: on -resume, publishDir skips
    // existing targets, so a file deleted from an existing output directory would not be restored
    output:
    tuple val(period), path("${period}s/*")

    script:
    """
    source ${params.venv}/bin/activate
    merge2D.py --batches ${batches} --target-period=${period} --results-dir=${period}s
    """
}
