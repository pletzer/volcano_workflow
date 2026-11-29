process INV2D {
    tag "${period}s batch ${batch}"
    publishDir "${params.outdir}/2D_batches/${period}s", mode: 'copy'

    input:
    tuple val(period), path(data), val(batch)

    output:
    tuple val(period), path("batch_${batch}.npz")

    script:
    def seed = params.seed != null ? "--seed=${params.seed}" : ''
    """
    source ${params.venv}/bin/activate
    inv2D.py --data=${data} --target-period=${period} --results-dir=. \\
        --cell-size=${params.cell_size} ${seed} \\
        --n-iterations=${params.inv2d_n_iterations} \\
        --burnin-iterations=${params.inv2d_burnin_iterations} \\
        --n-chains=${params.inv2d_n_chains} \\
        --chains-per-batch=${params.inv2d_chains_per_task} \\
        --batches=${batch} --partial
    """
}
