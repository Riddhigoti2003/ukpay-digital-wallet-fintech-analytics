.PHONY: setup pipeline test dashboard notebook clean all
PY ?= python

setup:      ## install dependencies
	$(PY) -m pip install -r requirements.txt
pipeline:   ## CSV -> SQLite -> analytics -> exports -> figures -> dashboard
	$(PY) run_pipeline.py
test:       ## run the unit / integration tests
	$(PY) -m pytest -q
dashboard:  ## rebuild docs/index.html from data/processed
	PYTHONPATH=src $(PY) -m ukpay.dashboard
notebook:   ## re-execute the analysis notebook in place
	$(PY) -m jupyter nbconvert --to notebook --execute --inplace notebooks/UKPay_Analytics.ipynb
clean:
	rm -rf data/ukpay.db data/processed/*.csv reports/figures/*.png .pytest_cache
all: pipeline test
