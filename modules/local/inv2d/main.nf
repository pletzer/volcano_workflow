process INV2D {
    tag "${meta.id}s batch ${batch}"

    input:
    tuple val(meta), path(data), val(batch)     // meta.id is the period

    output:
    tuple val(meta), path("batch_${batch}.npz")

    script:
    def args = task.ext.args ?: ''
    """
    source ${params.venv}/bin/activate
    inv2D.py --data=${data} --target-period=${meta.id} --results-dir=. \\
        --batches=${batch} --partial ${args}
    """
}
