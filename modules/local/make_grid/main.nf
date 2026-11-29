process MAKE_GRID {
    tag "${periods.size()} periods"

    input:
    tuple val(meta), val(periods), path(results)    // the periods and, in the same order, their 2D results

    // the grid point directories, published in <outdir>/grid
    output:
    tuple val(meta), path("grid/*", type: 'dir')

    script:
    def args = task.ext.args ?: ''
    """
    source ${params.venv}/bin/activate
    make_grid.py --data ${results} --periods ${periods.join(' ')} --results-dir=grid ${args}
    """
}
