process MAKE_GRID {
    publishDir params.outdir, mode: 'copy'

    input:
    val periods
    path results

    // the grid point directories, published in <outdir>/grid
    output:
    path "grid/*", type: 'dir'

    script:
    """
    source ${params.venv}/bin/activate
    make_grid.py --data ${results} --periods ${periods.join(' ')} --results-dir=grid
    """
}
