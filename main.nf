#!/usr/bin/env nextflow

/*
 * Bayesian surface-wave tomography of the Auckland volcanic field, see workflows/volcano.nf.
 * Use --entry <INV2D|MERGE2D|MAKE_GRID|INV1D> to start at any step.
 */

include { VOLCANO }    from './workflows/volcano'
include { checkParams } from './subworkflows/local/utils_volcano/main'

workflow {
    main:
    checkParams()
    VOLCANO()

    // only the results of the steps that run are published
    publish:
    batches    = VOLCANO.out.batches
    results_2d = VOLCANO.out.results_2d
    grid       = VOLCANO.out.grid
    results_1d = VOLCANO.out.results_1d
}

output {
    // the batch file of a task is published in 2D_batches/<period>s/
    batches {
        path { meta, _batch -> "2D_batches/${meta.id}s/" }
    }
    // the files of MERGE2D, MAKE_GRID and INV1D are in the directories <period>s/, grid/ and 1D/
    // of their task, which are kept
    results_2d {
        path '2D'
    }
    grid {
        path '.'
    }
    results_1d {
        path '.'
    }
}
